import {
  Log,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  FlutterPluginBinding,
} from '@ohos/flutter_ohos'
import { SJLogInfo } from './bridge/SJLogInfo'
import { SJLogBridge } from './bridge/SJLogBridge'
import { SJMethodParser } from '../../utils/SJUniqueKey'

const TAG: string = 'HarmonyLog'

/** SJLogPlugin **/
export class SJLogPlugin implements MethodCallHandler {
  private channel: MethodChannel | null = null

  constructor() {
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.channel?.setMethodCallHandler(null)
    this.channel = new MethodChannel(binding.getBinaryMessenger(), 'com.sijia.flutter/LogMethodChannel')
    this.channel.setMethodCallHandler(this)
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    if (this.channel != null) {
      this.channel.setMethodCallHandler(null)
      this.channel = null
    }
  }

  /** Flutter方法调用 **/
  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'nativeLog') {
      const logInfo: SJLogInfo = new SJLogInfo()
      logInfo.level = SJMethodParser.getInt(call, 'level') ?? 0
      logInfo.tag = SJMethodParser.getString(call, 'tag') ?? ''
      logInfo.tag1 = SJMethodParser.getString(call, 'tag1') ?? ''
      logInfo.tag2 = SJMethodParser.getString(call, 'tag2') ?? ''
      logInfo.tag3 = SJMethodParser.getString(call, 'tag3') ?? ''
      logInfo.msg = SJMethodParser.getString(call, 'msg') ?? ''
      logInfo.extra = SJMethodParser.getString(call, 'extra') ?? ''
      if (SJLogBridge.delegate != null) {
        SJLogBridge.delegate.log(logInfo)
      } else {
        if (logInfo.level === 2) {
          Log.e(TAG, logInfo.toString())
        } else if (logInfo.level === 1) {
          Log.i(TAG, logInfo.toString())
        } else {
          Log.d(TAG, logInfo.toString())
        }
      }
      result.success(true)
    } else if (call.method === 'nativeUserTrack') {
      const event: string = SJMethodParser.getString(call, 'event') ?? ''
      const extra: Map<Object, Object> = SJMethodParser.getMap(call, 'extra')
      const config: Map<Object, Object> = SJMethodParser.getMap(call, 'config')
      if (SJLogBridge.delegate != null) {
        SJLogBridge.delegate.ut(event, extra, config)
      } else {
        Log.d(TAG + ', nativeUserTrack', event + ', ' + extra.toString() + ', ' + config.toString())
      }
      result.success(true)
    } else {
      Log.e(TAG, 'notImplemented(), method=' + call.method)
      result.notImplemented()
    }
  }
}
