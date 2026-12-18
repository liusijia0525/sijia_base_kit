import {
  Log,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  FlutterPluginBinding,
} from '@ohos/flutter_ohos'
import { SJMethodParser } from '../../utils/SJUniqueKey'
import { SJCacheManager } from './SJCacheManager'

const TAG: string = 'HarmonyCache'

/** SJCachePlugin **/
export class SJCachePlugin implements MethodCallHandler {
  private channel: MethodChannel | null = null

  constructor() {
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.channel?.setMethodCallHandler(null)
    this.channel = new MethodChannel(binding.getBinaryMessenger(), 'com.sijia.flutter/CacheMethodChannel')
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
    if (call.method === 'memory_save') {
      const key: string | null = SJMethodParser.getString(call, 'key')
      const value: Object | null = SJMethodParser.args(call).get('data') ?? null
      if (key != null && key.length > 0 && value != null) {
        SJCacheManager.caches.set(key, value)
        result.success(true)
        return
      }
      result.success(false)
    } else if (call.method === 'memory_read') {
      const key: string | null = SJMethodParser.getString(call, 'key')
      if (key != null && key.length > 0) {
        const value = SJCacheManager.caches.get(key)
        result.success(value ?? null)
        return
      }
      result.success(null)
    } else if (call.method === 'memory_remove') {
      const key: string | null = SJMethodParser.getString(call, 'key')
      if (key != null && key.length > 0) {
        SJCacheManager.caches.delete(key)
        result.success(true)
        return
      }
      result.success(false)
    } else {
      Log.e(TAG, 'notImplemented(), method=' + call.method)
      result.notImplemented()
    }
  }
}
