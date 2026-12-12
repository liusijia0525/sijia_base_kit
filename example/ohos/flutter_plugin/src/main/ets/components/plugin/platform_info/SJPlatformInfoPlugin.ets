import {
  Log,
  EventChannel,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  FlutterPluginBinding,
} from '@ohos/flutter_ohos'
import { SJPlatformInfoBridge } from './bridge/SJPlatformInfoBridge'
import { SJMethodParser } from '../../utils/SJMethodParser'
import { EventSink, StreamHandler } from '@ohos/flutter_ohos/src/main/ets/plugin/common/EventChannel'
import { SJPlatformInfoPluginDelegate, SJPlatformInfoUtils } from './SJPlatformInfoUtils'
import { SJClosedEventHandler } from '../SJClosedEventHandler'

const TAG: string = 'HarmonyPlatformInfo'
const METHOD_CHANNEL_NAME: string = 'com.sijia.flutter/PlatformInfoMethodChannel'
const EVENT_CHANNEL_NAME: string = 'com.sijia.flutter/PlatformInfoEventChannel'

/**
 * 平台信息插件：方法通道处理数据读写，事件通道同步当前引擎的 App 前后台状态。
 * App 生命周期事件由宿主传入 SJPlatformInfoUtils 分发，每轮引擎绑定拥有独立事件流。
 */
export class SJPlatformInfoPlugin implements MethodCallHandler, SJPlatformInfoPluginDelegate {
  // 用对象身份区分绑定周期，避免旧引擎的延迟解绑清理新通道。
  private binding: FlutterPluginBinding | null = null
  // Dart 调用原生，读取平台、设备、用户信息或更新用户信息。
  private channel: MethodChannel | null = null
  // 原生发送 onEnterBackground / onEnterForeground 状态事件。
  private eventChannel: EventChannel | null = null
  // 本轮绑定的最新状态及订阅；解绑时整体关闭。
  private eventStream: SJPlatformInfoEventStream | null = null

  constructor() {
  }

  /** 重复绑定直接返回；切换引擎时先清理旧绑定，再建立新通道。 */
  onAttachedToEngine(binding: FlutterPluginBinding): void {
    if (this.binding === binding) {
      return
    }
    this.detach()
    this.binding = binding
    this.channel = new MethodChannel(binding.getBinaryMessenger(), METHOD_CHANNEL_NAME)
    this.channel.setMethodCallHandler(this)
    this.eventStream = new SJPlatformInfoEventStream()
    this.eventChannel = new EventChannel(binding.getBinaryMessenger(), EVENT_CHANNEL_NAME)
    this.eventChannel.setStreamHandler(this.eventStream)
    // 先建立事件流，再同步宿主已传入的状态；后续变化由宿主事件驱动。
    SJPlatformInfoUtils.addPluginDelegate(this)
  }

  /** 仅处理当前绑定，忽略已被替换的旧绑定回调。 */
  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    if (this.binding === binding) {
      this.detach()
    }
  }

  /** 注销代理、清理业务通道并关闭订阅；保留静态 cancel 响应完成关闭握手。 */
  private detach(): void {
    const binding = this.binding
    const channel = this.channel
    const eventChannel = this.eventChannel
    const eventStream = this.eventStream

    // 先使当前绑定失效，关闭旧 stream 时不再访问或清理新绑定字段。
    this.binding = null
    this.channel = null
    this.eventChannel = null
    this.eventStream = null
    SJPlatformInfoUtils.removePluginDelegate(this)
    channel?.setMethodCallHandler(null)
    if (eventChannel !== null) {
      eventChannel.setStreamHandler(null)
      if (binding !== null) {
        // EOS 会触发 Dart 发 cancel；先交给无状态应答器处理。
        SJClosedEventHandler.install(binding, EVENT_CHANNEL_NAME)
      }
    }
    eventStream?.close()
  }

  /** 接收进程级后台通知，由本轮事件流合并相同状态。 */
  appEnterBackground(): void {
    this.eventStream?.updateBackgroundState(true)
  }

  /** 接收进程级前台通知，向当前订阅同步或暂存最新状态。 */
  appEnterForeground(): void {
    this.eventStream?.updateBackgroundState(false)
  }

  /**
   * 通过宿主配置的 SJPlatformInfoBridge 读写信息，查询结果复制后交给通道。
   * 未配置桥接时查询返回空 Map，更新返回 false；未知方法报告未实现。
   */
  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'getPlatformInfo') {
      if (SJPlatformInfoBridge.delegate === null) {
        result.success(new Map<Object, Object>())
        return
      }
      const info = SJPlatformInfoBridge.delegate.getPlatformInfo()
      result.success(new Map<Object, Object>(info))
    } else if (call.method === 'getDeviceInfo') {
      if (SJPlatformInfoBridge.delegate === null) {
        result.success(new Map<Object, Object>())
        return
      }
      const info = SJPlatformInfoBridge.delegate.getDeviceInfo()
      result.success(new Map<Object, Object>(info))
    } else if (call.method === 'getUserInfo') {
      if (SJPlatformInfoBridge.delegate === null) {
        result.success(new Map<Object, Object>())
        return
      }
      const info = SJPlatformInfoBridge.delegate.getUserInfo()
      result.success(new Map<Object, Object>(info))
    } else if (call.method === 'updateUserInfo') {
      if (SJPlatformInfoBridge.delegate === null || !(call.args instanceof Map)) {
        result.success(false)
        return
      }
      const userInfo = new Map<Object, Object>(SJMethodParser.args(call))
      SJPlatformInfoBridge.delegate.updateUserInfo(userInfo)
      result.success(true)
    } else {
      Log.e(TAG, 'notImplemented(), method=' + call.method)
      result.notImplemented()
    }
  }
}

/**
 * 一个引擎绑定周期的事件订阅状态，订阅前只保存最新值。
 * 取消订阅保留状态供再次监听时重放；引擎解绑则关闭整个事件流。
 */
class SJPlatformInfoEventStream implements StreamHandler {
  // 当前订阅的接收器；取消或关闭时释放引用。
  private eventSink: EventSink | null = null
  // 关闭后拒绝晚到的监听和状态更新，新绑定会创建新的事件流。
  private closed: boolean = false
  // null 表示真实初始状态尚未到达，此时不预先发送前台或后台事件。
  private inBackground: boolean | null = null

  /** 建立订阅，并立即发送已知的最新状态。 */
  onListen(args: Object, events: EventSink): void {
    if (this.closed) {
      return
    }
    this.eventSink = events
    this.sendBackgroundState()
  }

  /** 只取消当前订阅，保留状态供热重启或重新订阅时同步。 */
  onCancel(args: Object): void {
    this.eventSink = null
  }

  /** 先使事件流失效并释放引用，再向现有订阅发送 EOS（流结束）。 */
  close(): void {
    this.closed = true
    const sink = this.eventSink
    this.eventSink = null
    this.inBackground = null
    if (sink !== null) {
      try {
        sink.endOfStream()
      } catch (error) {
        Log.e(TAG, 'Closing PlatformInfo event stream failed', error)
      }
    }
  }

  /** 合并重复状态；未订阅时暂存，已有订阅时立即发送。 */
  updateBackgroundState(background: boolean): void {
    if (this.closed || this.inBackground === background) {
      return
    }
    this.inBackground = background
    this.sendBackgroundState()
  }

  /** 只有订阅存在且状态已知时，才按 Dart 的 name/info 格式发送事件。 */
  private sendBackgroundState(): void {
    const sink = this.eventSink
    if (sink === null || this.inBackground === null) {
      return
    }
    const event: Map<Object, Object> = new Map()
    event.set('name', this.inBackground ? 'onEnterBackground' : 'onEnterForeground')
    event.set('info', new Map<Object, Object>())
    sink.success(event)
  }
}
