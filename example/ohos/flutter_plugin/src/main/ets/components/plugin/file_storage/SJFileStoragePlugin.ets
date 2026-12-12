import { common } from '@kit.AbilityKit'
import {
  Log,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  FlutterPluginBinding,
} from '@ohos/flutter_ohos'
import { SJFileStorageManager } from './SJFileStorageManager'
import { TEMP_DIR, WORK_DIR } from './SJFileStorageModuleConfig'
import { SJFileStorageDir } from './SJFileStorageDir'
import { SJMethodParser } from '../../utils/SJUniqueKey'

const TAG: string = 'HarmonyFileStorage'

/** SJFileStoragePlugin **/
export class SJFileStoragePlugin implements MethodCallHandler {
  private binding: FlutterPluginBinding | null = null
  private channel: MethodChannel | null = null

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.channel?.setMethodCallHandler(null)
    this.binding = binding
    this.channel = new MethodChannel(binding.getBinaryMessenger(), 'com.sijia.flutter/FileStorageMethodChannel')
    this.channel.setMethodCallHandler(this)
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    this.binding = null
    if (this.channel != null) {
      this.channel.setMethodCallHandler(null)
      this.channel = null
    }
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    const context = this.context()
    if (call.method === 'getStorageDir') {
      if (context == null) {
        result.success(null)
        return
      }
      result.success(SJFileStorageManager.getModuleDir(context, WORK_DIR, true))
      return
    }
    if (call.method === 'getTempDir') {
      if (context == null) {
        result.success(null)
        return
      }
      result.success(SJFileStorageManager.getModuleDir(context, TEMP_DIR, true))
      return
    }
    if (call.method === 'createDirAtPath') {
      const path = SJMethodParser.getString(call, 'path') ?? ''
      result.success(SJFileStorageDir.createDirectory(path))
      return
    }
    Log.e(TAG, 'notImplemented(), method=' + call.method)
    result.notImplemented()
  }

  private context(): common.Context | null {
    const context = this.binding?.getApplicationContext()
    if (context == null) {
      return null
    }
    return context as common.Context
  }

}
