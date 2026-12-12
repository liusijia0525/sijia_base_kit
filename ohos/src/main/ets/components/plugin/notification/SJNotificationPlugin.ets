import {
  Log,
  EventChannel,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  FlutterPluginBinding,
} from '@ohos/flutter_ohos'
import { EventSink, StreamHandler } from '@ohos/flutter_ohos/src/main/ets/plugin/common/EventChannel'
import { SJNotificationUtils } from './SJNotificationUtils'
import { SJClosedEventHandler } from '../SJClosedEventHandler'
import { SJMethodParser, SJStringUtils } from '../../utils/SJUniqueKey'

const TAG: string = 'HarmonyNotify'
const METHOD_CHANNEL_NAME: string = 'com.sijia.flutter/NotificationMethodChannel'
const EVENT_CHANNEL_NAME: string = 'com.sijia.flutter/NotificationEventChannel'

/** SJNotificationPlugin **/
export class SJNotificationPlugin implements MethodCallHandler {
  private binding: FlutterPluginBinding | null = null
  private channel: MethodChannel | null = null
  private event: EventChannel | null = null
  private eventSink: SJNotificationEventSink | null = null

  constructor() {
    this.eventSink = new SJNotificationEventSink()
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    // 同一绑定重复回调时保留现有订阅；更换引擎时先关闭旧绑定。
    if (this.binding === binding) {
      return
    }
    this.detach()
    this.binding = binding
    this.eventSink = new SJNotificationEventSink()
    this.channel = new MethodChannel(binding.getBinaryMessenger(), METHOD_CHANNEL_NAME)
    this.channel.setMethodCallHandler(this)
    this.event = new EventChannel(binding.getBinaryMessenger(), EVENT_CHANNEL_NAME)
    this.event.setStreamHandler(this.eventSink)
    SJNotificationUtils.addPlugin(this)
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    // 旧引擎迟到的解绑不能移除新引擎的通知通道。
    if (this.binding === binding) {
      this.detach()
    }
  }

  private detach(): void {
    const binding = this.binding
    const channel = this.channel
    const event = this.event
    const eventSink = this.eventSink

    // 先使当前绑定失效，关闭旧 stream 时不再访问或清理新绑定字段。
    this.binding = null
    this.channel = null
    this.event = null
    this.eventSink = null
    SJNotificationUtils.removePlugin(this)
    channel?.setMethodCallHandler(null)
    if (event !== null) {
      event.setStreamHandler(null)
      if (binding !== null) {
        // EOS 会触发 Dart 发 cancel；先交给无状态应答器处理。
        SJClosedEventHandler.install(binding, EVENT_CHANNEL_NAME)
      }
    }
    eventSink?.close()
  }

  /** Flutter方法调用 **/
  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'sendNotification') {
      const name = SJMethodParser.getString(call, 'name') ?? ''
      const info = SJMethodParser.getMap(call, 'info')
      SJNotificationUtils.sendNotificationToFlutter(name, info)
      result.success(true)
    } else {
      Log.e(TAG, 'notImplemented(), method=' + call.method)
      result.notImplemented()
    }
  }

  sendEventToFlutter(name: string, info: Map<Object, Object> | null): void {
    this.eventSink?.sendEventToFlutter(name, info)
  }
}

class SJNotificationEventSink implements StreamHandler {
  private eventSink: EventSink | null = null
  private closed: boolean = false

  onListen(args: Object, events: EventSink): void {
    if (!this.closed) {
      this.eventSink = events
    }
  }

  onCancel(args: Object): void {
    this.eventSink = null
  }

  close(): void {
    this.closed = true
    const sink = this.eventSink
    this.eventSink = null
    if (sink != null) {
      try {
        sink.endOfStream()
      } catch (_) {
        // A closed engine messenger must not prevent detaching the channels.
        Log.e('SJNotificationPlugin', 'Closing the notification stream failed')
      }
    }
  }

  /**
   * Send event to Flutter
   */
  sendEventToFlutter(name: string, info: Map<Object, Object> | null): void {
    // Check
    if (this.eventSink === null) {
      Log.i('SJNotificationPlugin', 'eventSink is null')
      return
    }
    if (SJStringUtils.isEmpty(name)) {
      Log.i('SJNotificationPlugin', 'name is null')
      return
    }

    // Event
    const event: Map<Object, Object> = new Map()
    event.set('name', name)
    if (info != null) {
      event.set('info', info)
    }

    // Send
    this.eventSink.success(event)
  }
}
