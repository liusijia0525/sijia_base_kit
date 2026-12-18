import {
  Log,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  FlutterPluginBinding,
} from '@ohos/flutter_ohos'
import { SJCrashBridge } from './bridge/SJCrashBridge'
import { SJMethodParser } from '../../utils/SJUniqueKey'

const TAG: string = 'HarmonyCrash'

/** SJCrashPlugin **/
export class SJCrashPlugin implements MethodCallHandler {
  private channel: MethodChannel | null = null

  constructor() {
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.channel?.setMethodCallHandler(null)
    this.channel = new MethodChannel(binding.getBinaryMessenger(), 'com.sijia.flutter/CrashMethodChannel')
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
    if (call.method === 'post') {
      const exception: string = SJMethodParser.getString(call, 'exception') ?? ''
      const stack: string = SJMethodParser.getString(call, 'stack') ?? ''
      if (SJCrashBridge.delegate != null) {
        SJCrashBridge.delegate.crash(exception, stack)
      } else {
        Log.e(TAG, exception)
        Log.e(TAG, stack)
      }
      result.success(true)
    } else {
      Log.e(TAG, 'notImplemented(), method=' + call.method)
      result.notImplemented()
    }
  }
}
