import { socket } from '@kit.NetworkKit'
import { util } from '@kit.ArkTS'
import { BusinessError } from '@kit.BasicServicesKit'
import { SJNotificationUtils } from '../../notification/SJNotificationUtils'
import { SJLogUtils } from '../../log/SJLogUtils'

const SERVER_NAME: string = 'AirTransferServer'
const PORT: number = 9696
const BUFFER_SIZE: number = 20480
const MAX_JSON_DEPTH: number = 32
const BIND_TIMEOUT_MS: number = 3000
const RESTART_DELAY_MS: number = 1000

export type SJUDPBroadcastStartCallback = (ticket: number, started: boolean) => void

/** 一个引擎的订阅入口；close 后永久失效，每次 start 分配独立票据。 */
export class UDPBroadcastSubscription {
  private receiver: UDPBroadcastReceiver

  constructor(receiver: UDPBroadcastReceiver) {
    this.receiver = receiver
  }

  start(callback: SJUDPBroadcastStartCallback): void {
    this.receiver.startSubscription(this, callback)
  }

  stop(ticket: number): boolean {
    return this.receiver.stopSubscription(this, ticket)
  }

  close(): void {
    this.receiver.closeSubscription(this)
  }
}

/** 每轮绑定有独立结果，旧异步回调不能修改新一轮监听。 */
class UDPBroadcastStartRequest {
  socket: socket.UDPSocket | null = null
  bound: boolean = false
  binding: Promise<boolean>
  operation: Promise<void> = Promise.resolve()
  timeoutTimer: number | null = null
  private cancelled: Promise<boolean>
  private resolveCancelled: (() => void) | null = null
  private resolveBinding: ((started: boolean) => void) | null = null

  constructor() {
    this.binding = new Promise<boolean>((resolve) => {
      this.resolveBinding = resolve
    })
    this.cancelled = new Promise<boolean>((resolve) => {
      this.resolveCancelled = () => resolve(false)
    })
  }

  finishBind(started: boolean): void {
    if (this.timeoutTimer !== null) {
      clearTimeout(this.timeoutTimer)
      this.timeoutTimer = null
    }
    const resolve = this.resolveBinding
    this.resolveBinding = null
    resolve?.(started)
  }

  /** 停止时不等待 native bind/options 回调；旧任务随后完成也不能重新接管 socket。 */
  cancel(): void {
    const resolve = this.resolveCancelled
    this.resolveCancelled = null
    resolve?.()
    this.finishBind(false)
  }

  waitOperation(operation: Promise<void>): Promise<boolean> {
    return Promise.race([operation.then(() => true), this.cancelled])
  }
}

/** 在 ArkTS 主线程共享 IPv4 UDP 监听，异步网络操作不会阻塞 Flutter 方法调用。 */
export class UDPBroadcastReceiver {
  private static readonly instance: UDPBroadcastReceiver = new UDPBroadcastReceiver()
  private readonly subscriptions: Map<UDPBroadcastSubscription, Set<number>> = new Map()
  private readonly ticketOwners: Map<number, UDPBroadcastSubscription> = new Map()
  private nextTicket: number = 0
  private currentStart: UDPBroadcastStartRequest | null = null
  private restartTimer: number | null = null
  // 鸿蒙 close 是异步操作，新 socket 等上一轮完全关闭后再绑定相同端口。
  private closeBarrier: Promise<void> = Promise.resolve()

  private constructor() {
  }

  static shared(): UDPBroadcastReceiver {
    return UDPBroadcastReceiver.instance
  }

  createSubscription(): UDPBroadcastSubscription {
    const subscription = new UDPBroadcastSubscription(this)
    this.subscriptions.set(subscription, new Set<number>())
    return subscription
  }

  /** 先同步登记票据，再异步等待实际端口绑定。 */
  startSubscription(subscription: UDPBroadcastSubscription, callback: SJUDPBroadcastStartCallback): void {
    const tickets = this.subscriptions.get(subscription)
    if (tickets === undefined) {
      this.replyStartResult(subscription, callback, 0, false)
      return
    }
    do {
      this.nextTicket = this.nextTicket >= Number.MAX_SAFE_INTEGER ? 1 : this.nextTicket + 1
    } while (this.ticketOwners.has(this.nextTicket))
    const ticket = this.nextTicket
    tickets.add(ticket)
    this.ticketOwners.set(ticket, subscription)
    this.finishStart(subscription, ticket, callback)
  }

  private async finishStart(subscription: UDPBroadcastSubscription, ticket: number,
    callback: SJUDPBroadcastStartCallback): Promise<void> {
    let started: boolean = false
    let request: UDPBroadcastStartRequest | null = null
    try {
      request = this.beginStart()
      started = await request.binding
      started = started && this.currentStart === request && request.bound &&
        this.ticketOwners.get(ticket) === subscription
    } catch (error) {
      SJLogUtils.e('startBroadcastReceiver 失败', error.toString(), 'AirTransfer', 'UDP')
    }
    if (!started) {
      this.stopSubscription(subscription, ticket)
    }
    SJLogUtils.d('UDP 启动结果', `ticket=${ticket} started=${started}`, 'AirTransfer', 'UDP')
    this.replyStartResult(subscription, callback, ticket, started, request)
  }

  /** 异步回传前再次检查归属，停止或解绑后的票据不能回传成功。 */
  private replyStartResult(subscription: UDPBroadcastSubscription, callback: SJUDPBroadcastStartCallback,
    ticket: number, started: boolean, request: UDPBroadcastStartRequest | null = null): void {
    Promise.resolve().then(() => {
      const accepted = started && request !== null && this.currentStart === request && request.bound &&
        this.ticketOwners.get(ticket) === subscription
      if (started && !accepted) {
        this.stopSubscription(subscription, ticket)
      }
      SJLogUtils.d('回传启动结果', `ticket=${ticket} started=${accepted}`, 'AirTransfer', 'UDP')
      try {
        callback(ticket, accepted)
      } catch (error) {
        SJLogUtils.e('startBroadcastReceiver 返回结果失败', error.toString(), 'AirTransfer', 'UDP')
      }
    })
  }

  /** 不存在或属于其他引擎的票据不影响任何订阅。 */
  stopSubscription(subscription: UDPBroadcastSubscription, ticket: number): boolean {
    if (this.ticketOwners.get(ticket) !== subscription) {
      return false
    }
    this.ticketOwners.delete(ticket)
    this.subscriptions.get(subscription)?.delete(ticket)
    this.stopIfUnused()
    return true
  }

  closeSubscription(subscription: UDPBroadcastSubscription): void {
    const tickets = this.subscriptions.get(subscription)
    if (tickets === undefined) {
      return
    }
    tickets.forEach((ticket: number) => {
      this.ticketOwners.delete(ticket)
    })
    this.subscriptions.delete(subscription)
    this.stopIfUnused()
  }

  private stopIfUnused(): void {
    if (this.ticketOwners.size === 0) {
      this.cancelRestart()
      const request = this.currentStart
      if (request !== null) {
        this.stopRequest(request)
      }
    }
  }

  private beginStart(): UDPBroadcastStartRequest {
    this.cancelRestart()
    if (this.currentStart !== null) {
      return this.currentStart
    }
    const request = new UDPBroadcastStartRequest()
    this.currentStart = request
    // 每轮都设期限，自动重连也不能无限等候某个 native 异步任务。
    request.timeoutTimer = setTimeout(() => {
      this.socketFailed(request, 'UDP 绑定超时')
    }, BIND_TIMEOUT_MS)
    request.operation = this.bindSocket(request)
    return request
  }

  private async bindSocket(request: UDPBroadcastStartRequest): Promise<void> {
    try {
      SJLogUtils.d('开始绑定 UDP', `0.0.0.0:${PORT}`, 'AirTransfer', 'UDP')
      if (!await request.waitOperation(this.closeBarrier)) {
        return
      }
      if (this.currentStart !== request) {
        SJLogUtils.d('取消 UDP 绑定', '等待上一轮关闭期间订阅已停止', 'AirTransfer', 'UDP')
        return
      }
      const receiverSocket = socket.constructUDPSocketInstance()
      request.socket = receiverSocket
      receiverSocket.on('message', (info: socket.SocketMessageInfo) => {
        try {
          const remote = info.remoteInfo
          SJLogUtils.d('收到 UDP 报文',
            `${info.message.byteLength} bytes ${remote.address}:${remote.port}`, 'AirTransfer', 'UDP')
          this.deliver(request, info.message)
        } catch (error) {
          SJLogUtils.e('处理 UDP 报文失败', error.toString(), 'AirTransfer', 'UDP')
        }
      })
      receiverSocket.on('error', (error: BusinessError) => {
        SJLogUtils.e('UDP 套接字错误', `code=${error.code} message=${error.message}`, 'AirTransfer', 'UDP')
        this.socketFailed(request, error.toString())
      })
      receiverSocket.on('close', () => {
        this.socketFailed(request, 'UDP 套接字已关闭')
      })
      // 鸿蒙要求先 bind，再设置 UDP 选项；所有订阅始终复用这一只 socket。
      if (!await request.waitOperation(receiverSocket.bind({ address: '0.0.0.0', port: PORT, family: 1 }))) {
        return
      }
      SJLogUtils.d('UDP bind 成功', `0.0.0.0:${PORT}`, 'AirTransfer', 'UDP')
      if (this.currentStart !== request) {
        SJLogUtils.d('取消 UDP 绑定', 'bind 返回后订阅已停止', 'AirTransfer', 'UDP')
        return
      }
      // 部分系统在端口占用时会退回随机端口，不能把这种情况报告为发现服务已启动。
      const addressRequest = receiverSocket.getLocalAddress()
      if (!await request.waitOperation(addressRequest.then(() => {}))) {
        return
      }
      const localAddress = await addressRequest
      SJLogUtils.d('UDP 本地地址', `${localAddress.address}:${localAddress.port}`, 'AirTransfer', 'UDP')
      if (this.currentStart !== request) {
        SJLogUtils.d('取消 UDP 绑定', '读取本地地址后订阅已停止', 'AirTransfer', 'UDP')
        return
      }
      if (localAddress.port !== PORT) {
        throw new Error(`UDP 未绑定预期端口 ${PORT}，实际端口 ${localAddress.port}`)
      }
      if (!await request.waitOperation(receiverSocket.setExtraOptions({
        reuseAddress: true,
        broadcast: true,
        receiveBufferSize: BUFFER_SIZE,
      }))) {
        return
      }
      SJLogUtils.d('UDP 选项已设置',
        `reuseAddress=true broadcast=true receiveBufferSize=${BUFFER_SIZE}`, 'AirTransfer', 'UDP')
      if (this.currentStart !== request) {
        SJLogUtils.d('取消 UDP 绑定', '设置选项后订阅已停止', 'AirTransfer', 'UDP')
        return
      }
      request.bound = true
      request.finishBind(true)
      SJLogUtils.d('UDP 监听已就绪', `port=${PORT}`, 'AirTransfer', 'UDP')
    } catch (error) {
      this.socketFailed(request, error.toString())
    }
  }

  /** 异常关闭后仍有订阅则延迟重绑，旧轮次的 error/close 回调直接忽略。 */
  private socketFailed(request: UDPBroadcastStartRequest, message: string): void {
    if (this.currentStart !== request) {
      return
    }
    SJLogUtils.e('UDP 绑定或接收失败', message, 'AirTransfer', 'UDP')
    this.stopRequest(request)
    if (this.ticketOwners.size > 0) {
      this.restartTimer = setTimeout(() => {
        this.restartTimer = null
        if (this.ticketOwners.size > 0 && this.currentStart === null) {
          this.beginStart()
        }
      }, RESTART_DELAY_MS)
    }
  }

  private cancelRestart(): void {
    if (this.restartTimer !== null) {
      clearTimeout(this.restartTimer)
      this.restartTimer = null
    }
  }

  private stopRequest(request: UDPBroadcastStartRequest): void {
    if (this.currentStart !== request) {
      return
    }
    SJLogUtils.d('关闭 UDP 监听', `port=${PORT}`, 'AirTransfer', 'UDP')
    this.currentStart = null
    request.bound = false
    request.cancel()
    this.closeBarrier = this.closeBarrier.then(() => this.closeSocket(request))
  }

  private async closeSocket(request: UDPBroadcastStartRequest): Promise<void> {
    // 先让可取消的 ArkTS 操作链退出，再关闭 native socket；不等可能永不返回的 bind 回调。
    await request.operation
    const receiverSocket = request.socket
    if (receiverSocket === null) {
      return
    }
    try {
      receiverSocket.off('message')
      receiverSocket.off('error')
      receiverSocket.off('close')
    } catch (error) {
      SJLogUtils.e('移除 UDP 监听失败', error.toString(), 'AirTransfer', 'UDP')
    }
    try {
      await receiverSocket.close()
    } catch (error) {
      SJLogUtils.e('关闭 UDP 监听失败', error.toString(), 'AirTransfer', 'UDP')
    }
  }

  /** 每个报文独立解码、过滤和交付；畸形报文不影响后续发现。 */
  private deliver(request: UDPBroadcastStartRequest, packet: ArrayBuffer): void {
    if (this.currentStart !== request) {
      SJLogUtils.d('丢弃 UDP 报文', '监听轮次已结束', 'AirTransfer', 'UDP')
      return
    }
    if (!request.bound) {
      SJLogUtils.d('丢弃 UDP 报文', '端口尚未绑定完成', 'AirTransfer', 'UDP')
      return
    }
    if (this.ticketOwners.size === 0) {
      SJLogUtils.d('丢弃 UDP 报文', '没有有效订阅', 'AirTransfer', 'UDP')
      return
    }
    if (packet.byteLength === 0) {
      SJLogUtils.d('丢弃 UDP 报文', '空报文', 'AirTransfer', 'UDP')
      return
    }
    if (packet.byteLength > BUFFER_SIZE) {
      SJLogUtils.d('丢弃 UDP 报文', `超过长度限制 ${packet.byteLength}`, 'AirTransfer', 'UDP')
      return
    }
    try {
      const decoder = util.TextDecoder.create('utf-8', { fatal: true })
      const text = decoder.decodeToString(new Uint8Array(packet)).trim()
      if (!text.startsWith('{') || !text.endsWith('}')) {
        SJLogUtils.d('丢弃 UDP 报文', `不是 JSON 对象 ${this.preview(text)}`, 'AirTransfer', 'UDP')
        return
      }
      if (!this.isJsonDepthSafe(text)) {
        SJLogUtils.d('丢弃 UDP 报文', 'JSON 嵌套过深或括号不完整', 'AirTransfer', 'UDP')
        return
      }
      const server = JSON.parse(text) as Record<string, Object | null>
      if (server['name'] !== SERVER_NAME) {
        SJLogUtils.d('丢弃 UDP 报文', `name=${String(server['name'])} ${this.preview(text)}`, 'AirTransfer', 'UDP')
        return
      }
      const payload = this.toCodecMap(server)
      // socket 回调运行于创建 socket 的 ArkTS 线程；不再切换线程或缓存广播。
      if (this.currentStart !== request || !request.bound || this.ticketOwners.size === 0) {
        SJLogUtils.d('丢弃 UDP 报文', '解析期间订阅已停止', 'AirTransfer', 'UDP')
        return
      }
      SJLogUtils.d('交付 AirTransfer 广播', this.preview(text), 'AirTransfer', 'UDP')
      SJNotificationUtils.sendNotificationToFlutter(SERVER_NAME, payload)
    } catch (error) {
      SJLogUtils.e('解析或交付 AirTransfer 广播失败', error.toString(), 'AirTransfer', 'UDP')
    }
  }

  private preview(text: string): string {
    const compact = text.replace(/\s+/g, ' ')
    return compact.length <= 180 ? compact : `${compact.substring(0, 180)}...`
  }

  /** 先非递归限制深度，再调用 JSON.parse，忽略字符串及转义中的括号。 */
  private isJsonDepthSafe(text: string): boolean {
    let depth: number = 0
    let inString: boolean = false
    let escaped: boolean = false
    for (let index = 0; index < text.length; index++) {
      const character = text.charAt(index)
      if (inString) {
        if (escaped) {
          escaped = false
        } else if (character === '\\') {
          escaped = true
        } else if (character === '"') {
          inString = false
        }
      } else if (character === '"') {
        inString = true
      } else if (character === '{' || character === '[') {
        if (++depth > MAX_JSON_DEPTH) {
          return false
        }
      } else if (character === '}' || character === ']') {
        if (--depth < 0) {
          return false
        }
      }
    }
    return depth === 0 && !inString
  }

  /** StandardMessageCodec 不支持普通 Record，递归保留 Map、数组及 null。 */
  private toCodecMap(record: Record<string, Object | null>): Map<Object, Object> {
    const map: Map<Object, Object> = new Map<Object, Object>()
    Object.keys(record).forEach((key: string) => {
      map.set(key, this.toCodecValue(record[key]) as Object)
    })
    return map
  }

  private toCodecValue(value: Object | null): Object | null {
    if (value === null) {
      return null
    }
    if (Array.isArray(value)) {
      const list: Array<Object | null> = []
      for (const item of value as Array<Object | null>) {
        list.push(this.toCodecValue(item))
      }
      return list
    }
    if (typeof value === 'object') {
      return this.toCodecMap(value as Record<string, Object | null>)
    }
    return value
  }
}
