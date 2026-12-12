import { FlutterEngine, MethodCall, MethodChannel, MethodResult } from '@ohos/flutter_ohos'
import http from '@ohos.net.http'
import { DeepTestProbe } from './DeepTestHost'
import { SJMapParser, SJMethodParser } from 'sijia_base_kit/src/main/ets/components/utils/SJUniqueKey'
import { SJCacheManager } from 'sijia_base_kit/src/main/ets/components/plugin/cache/SJCacheManager'
import { SJLogBridge, SJLogDelegate } from 'sijia_base_kit/src/main/ets/components/plugin/log/bridge/SJLogBridge'
import { SJLogInfo } from 'sijia_base_kit/src/main/ets/components/plugin/log/bridge/SJLogInfo'
import { SJCrashBridge, SJCrashDelegate } from 'sijia_base_kit/src/main/ets/components/plugin/crash/bridge/SJCrashBridge'
import { SJNotificationBridge, SJNotificationDelegate } from 'sijia_base_kit/src/main/ets/components/plugin/notification/bridge/SJNotificationBridge'
import { SJNotificationUtils } from 'sijia_base_kit/src/main/ets/components/plugin/notification/SJNotificationUtils'
import { SJNetworkBridge, SJNetworkDelegate } from 'sijia_base_kit/src/main/ets/components/plugin/network/bridge/SJNetworkBridge'
import { SJNetworkUtils } from 'sijia_base_kit/src/main/ets/components/plugin/network/SJNetworkUtils'
import { SJNetworkRequest } from 'sijia_base_kit/src/main/ets/components/plugin/network/bridge/SJNetworkRequest'
import { SJNetworkResponse, SJNetworkResponseCallback } from 'sijia_base_kit/src/main/ets/components/plugin/network/bridge/SJNetworkResponse'
import { SJFileStorageDir } from 'sijia_base_kit/src/main/ets/components/plugin/file_storage/SJFileStorageDir'
import { AirTransferPlugin } from 'sijia_base_kit/src/main/ets/components/plugin/air_transfer/AirTransferPlugin'

class CapturedLog implements SJLogDelegate {
  private owner: PackageProbe
  constructor(owner: PackageProbe) { this.owner = owner }
  log(info: SJLogInfo): void {
    this.owner.record('log', new Map<string, Object>([
      ['level', info.level], ['tag', info.tag], ['tag1', info.tag1], ['tag2', info.tag2], ['tag3', info.tag3],
      ['msg', info.msg], ['extra', info.extra], ['formatted', info.toString()]
    ]))
  }
  ut(event: string, extra: Map<Object, Object> | null, config: Map<Object, Object> | null): void {
    this.owner.record('ut', new Map<string, Object>([['event', event], ['extra', extra ?? new Map()], ['config', config ?? new Map()]]))
  }
}
class CapturedCrash implements SJCrashDelegate {
  private owner: PackageProbe
  constructor(owner: PackageProbe) { this.owner = owner }
  crash(exception: string, stack: string): void {
    this.owner.record('crash', new Map<string, Object>([['exception', exception], ['stack', stack]]))
  }
}
class CapturedNotification implements SJNotificationDelegate {
  private owner: PackageProbe
  constructor(owner: PackageProbe) { this.owner = owner }
  receiveEventFromFlutter(name: string, info: Map<Object, Object> | null): void {
    this.owner.record('notification', new Map<string, Object>([['name', name], ['info', info ?? new Map()]]))
  }
}
class ActiveRequest {
  active: boolean = true
  request: SJNetworkRequest
  task: http.HttpRequest
  callback: SJNetworkResponseCallback
  constructor(request: SJNetworkRequest, task: http.HttpRequest, callback: SJNetworkResponseCallback) {
    this.request = request
    this.task = task
    this.callback = callback
  }
}
class LocalHttpDelegate implements SJNetworkDelegate {
  available: boolean = true
  state: number = 2
  mode: string = 'http'
  private pending: Map<string, ActiveRequest> = new Map()
  private owner: PackageProbe
  constructor(owner: PackageProbe) { this.owner = owner }
  pendingCount(): number { return this.pending.size }
  request(value: SJNetworkRequest, callback: SJNetworkResponseCallback): void {
    this.owner.record('request', new Map<string, Object>([
      ['requestId', value.requestId], ['method', value.method], ['url', value.url],
      ['body', value.body], ['headers', value.headers], ['config', value.config], ['mode', this.mode]
    ]))
    if (this.mode === 'throw') throw new Error('deep-test-delegate-throw')
    if (!value.url.startsWith('http://127.0.0.1:')) {
      callback(SJNetworkResponse.error('Deep-test HTTP delegate accepts loopback only'))
      return
    }
    const task = http.createHttp()
    const pending = new ActiveRequest(value, task, callback)
    this.pending.set(value.requestId, pending)
    const options: http.HttpRequestOptions = {}
    options.method = value.method as http.RequestMethod
    options.expectDataType = http.HttpDataType.STRING
    options.connectTimeout = 5000
    options.readTimeout = 10000
    const headers: Record<string, string> = {}
    value.headers.forEach((v: Object, k: Object) => { headers[String(k)] = String(v) })
    headers['Content-Type'] = 'application/json'
    options.header = headers
    if (value.method !== 'GET') options.extraData = SJMapParser.toJson(value.body)
    task.request(value.url, options).then((answer: http.HttpResponse) => {
      if (!pending.active) return
      const response = SJNetworkResponse.json(String(answer.result))
      response.code = Number(answer.responseCode)
      if (response.code >= 400 && response.error.length === 0) response.error = `http-${response.code}`
      this.finish(pending, response)
    }).catch((error: Error) => {
      this.finish(pending, SJNetworkResponse.error(String(error)))
    })
  }
  private finish(pending: ActiveRequest, response: SJNetworkResponse): void {
    if (!pending.active) return
    pending.active = false
    this.pending.delete(pending.request.requestId)
    pending.task.destroy()
    this.owner.record('response', new Map<string, Object>([['requestId', pending.request.requestId], ['code', response.code], ['error', response.error]]))
    pending.callback(response)
    if (this.mode === 'duplicate') {
      this.owner.record('duplicateCallback', new Map<string, Object>([['requestId', pending.request.requestId]]))
      pending.callback(response)
    }
  }
  cancelRequestId(requestId: string): void {
    this.owner.record('cancel', new Map<string, Object>([['requestId', requestId], ['matched', this.pending.has(requestId)]]))
    const pending = this.pending.get(requestId)
    if (pending) this.finish(pending, SJNetworkResponse.error('deep-test-cancelled', -999))
  }
  isAvailable(): boolean { return this.available }
  networkState(): number { return this.state }
}

/** Test-only value observations. No plugin/engine/Ability is kept strongly. */
export class PackageProbe implements DeepTestProbe {
  private history: Array<Map<string, Object>> = []
  private sequence: number = 0
  private children: Map<string, WeakRef<FlutterEngine>> = new Map()
  private network: LocalHttpDelegate = new LocalHttpDelegate(this)
  private configured: boolean = false
  private install(): void {
    SJLogBridge.delegate = new CapturedLog(this)
    SJCrashBridge.delegate = new CapturedCrash(this)
    SJNotificationBridge.delegate = new CapturedNotification(this)
    SJNetworkBridge.delegate = this.network
    this.configured = true
  }
  record(kind: string, values: Map<string, Object>): void {
    const entry = new Map<string, Object>(values)
    entry.set('kind', kind)
    entry.set('sequence', ++this.sequence)
    this.history.push(entry)
  }
  snapshot(): Map<string, Object> {
    const alive: Array<string> = []
    this.children.forEach((reference: WeakRef<FlutterEngine>, id: string) => { if (reference.deref()) alive.push(id) })
    return new Map<string, Object>([
      ['configured', this.configured], ['networkDelegateConfigured', SJNetworkBridge.delegate === this.network],
      ['networkMode', this.network.mode], ['networkPending', this.network.pendingCount()],
      ['networkAvailable', this.network.available], ['networkState', this.network.state],
      ['cacheEntries', SJCacheManager.caches.size], ['history', this.history.slice()], ['probeEngineAliveIds', alive]
    ])
  }
  onMethodCall(call: MethodCall, result: MethodResult, engine: FlutterEngine): boolean {
    const args = SJMethodParser.args(call)
    if (call.method === 'probe.configure') {
      this.install()
      result.success(this.snapshot())
    } else if (call.method === 'probe.networkState') {
      this.network.available = SJMethodParser.getBoolean(call, 'available') ?? true
      this.network.state = SJMethodParser.getInt(call, 'state') ?? 2
      SJNetworkUtils.onNetworkChanged(this.network.available, this.network.state)
      result.success(true)
    } else if (call.method === 'probe.networkMode') {
      this.network.mode = SJMethodParser.getString(call, 'mode') ?? 'http'
      SJNetworkBridge.delegate = this.network
      result.success(true)
    } else if (call.method === 'probe.networkDelegate') {
      SJNetworkBridge.delegate = SJMethodParser.getBoolean(call, 'enabled') === false ? null : this.network
      result.success(true)
    } else if (call.method === 'probe.notify' || call.method === 'probe.notifyAfter') {
      const name = SJMethodParser.getString(call, 'name') ?? ''
      const info = SJMethodParser.getMap(call, 'info')
      if (call.method === 'probe.notifyAfter') {
        const delay = SJMethodParser.getInt(call, 'delayMillis') ?? 800
        setTimeout(() => SJNotificationUtils.sendNotificationToFlutter(name, info), delay)
      } else SJNotificationUtils.sendNotificationToFlutter(name, info)
      result.success(true)
    } else if (call.method === 'probe.relativePath') {
      result.success(SJFileStorageDir.isRelativePath(SJMethodParser.getString(call, 'path') ?? ''))
    } else if (call.method === 'probe.udpUnattached') {
      const count = SJMethodParser.getInt(call, 'count') ?? 20
      if (!Number.isSafeInteger(count) || count < 0 || count > 1000) {
        result.error('deep_test_invalid_count', 'count must be an integer from 0 to 1000.', null)
      } else {
        // 收尾诊断按需调用：只构造后丢弃，不绑定引擎、不启动 socket，也不保存实例。
        // 接收器没有公开订阅统计接口，订阅保留情况由调用前后的 Ark 堆快照核对。
        for (let index = 0; index < count; index++) {
          new AirTransferPlugin()
        }
        result.success(new Map<string, Object>([
          ['constructed', count], ['attached', 0], ['startRequests', 0]
        ]))
      }
    } else if (call.method === 'probe.childEvent') {
      const id = SJMethodParser.getString(call, 'engineId') ?? ''
      if (id.length > 0) this.children.set(id, new WeakRef(engine))
      if (SJMethodParser.getString(call, 'type') === 'ready') this.install()
      const entry = new Map<string, Object>()
      args.forEach((value: Object, key: Object) => { entry.set(String(key), value) })
      this.record('child', entry)
      result.success(true)
    } else if (call.method === 'probe.childAction') {
      const id = SJMethodParser.getString(call, 'engineId') ?? ''
      const child = this.children.get(id)?.deref()
      if (!child) result.error('deep_test_child_gone', id, null)
      else new MethodChannel(child.getDartExecutor().getBinaryMessenger(), 'sj_deep_test/host').invokeMethod('childAction', args, result)
    } else return false
    return true
  }
}
