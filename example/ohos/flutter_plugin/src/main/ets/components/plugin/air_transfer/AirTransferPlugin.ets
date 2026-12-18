import {
  FlutterPluginBinding,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
} from '@ohos/flutter_ohos'
import { SJMethodParser } from '../../utils/SJMethodParser'
import { SJLogUtils } from '../log/SJLogUtils'
import { UDPBroadcastReceiver, UDPBroadcastSubscription } from './udp/UDPBroadcastReceiver'

/** 桥接 Flutter 的发现请求；票据和 UDP 生命周期由共享接收器管理。 */
export class AirTransferPlugin implements MethodCallHandler {
  private channel: MethodChannel | null = null
  private subscription: UDPBroadcastSubscription | null = null

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.subscription?.close()
    this.subscription = UDPBroadcastReceiver.shared().createSubscription()
    this.channel?.setMethodCallHandler(null)
    this.channel = new MethodChannel(binding.getBinaryMessenger(), 'com.sijia.flutter/AirTransferMethodChannel')
    this.channel.setMethodCallHandler(this)
  }

  /** 引擎退出只释放本引擎持有的订阅。 */
  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    this.channel?.setMethodCallHandler(null)
    this.channel = null
    this.subscription?.close()
    this.subscription = null
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'startBroadcastReceiver') {
      SJLogUtils.d('startBroadcastReceiver', '', 'AirTransfer', 'HarmonyPlugin')
      this.subscription?.start((ticket: number, started: boolean) => {
        SJLogUtils.d('startBroadcastReceiver 结果', `ticket=${ticket} started=${started}`, 'AirTransfer',
          'HarmonyPlugin')
        const payload: Map<Object, Object> = new Map<Object, Object>()
        payload.set('ticket', ticket)
        payload.set('started', started)
        result.success(payload)
      })
      return
    }
    if (call.method === 'stopBroadcastReceiver') {
      const rawTicket = SJMethodParser.args(call).get('ticket')
      const ticket = typeof rawTicket === 'number' && Number.isSafeInteger(rawTicket) ? rawTicket : 0
      const stopped = this.subscription?.stop(ticket)
      SJLogUtils.d('stopBroadcastReceiver 结果', `ticket=${ticket} stopped=${stopped}`, 'AirTransfer', 'HarmonyPlugin')
      result.success(stopped)
      return
    }
    result.notImplemented()
  }
}
