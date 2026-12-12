import {
  Log,
  PathUtils,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  FlutterPluginBinding,
} from '@ohos/flutter_ohos'
import { SJMethodParser } from '../../utils/SJUniqueKey'
import { SJFileStorageDir } from '../file_storage/SJFileStorageDir'
import { SJFlutterAssetPath } from './SJFlutterAssetPath'

const TAG: string = 'HarmonyFilePath'

export class SJFilePathPlugin implements MethodCallHandler {
  private binding: FlutterPluginBinding | null = null
  private channel: MethodChannel | null = null

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.channel?.setMethodCallHandler(null)
    this.binding = binding
    this.channel = new MethodChannel(binding.getBinaryMessenger(), 'com.sijia.flutter/FilePathMethodChannel')
    this.channel.setMethodCallHandler(this)
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    this.binding = null
    if (this.channel !== null) {
      this.channel.setMethodCallHandler(null)
      this.channel = null
    }
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'lookupPathForAsset') {
      result.success(new SJFlutterAssetPath(this.binding?.getApplicationContext() ?? null).lookupPathForAsset(
        SJMethodParser.getString(call, 'flutterAssetPath') ?? '',
        SJMethodParser.getString(call, 'package') ?? ''))
      return
    }
    // HarmonyOS has no Android-style application-specific external volumes.
    if (call.method === 'getExternalStorageDirectory' || call.method === 'getExternalStorageDirectories' ||
      call.method === 'getExternalCacheDirectories') {
      result.success(null)
      return
    }
    const context = this.binding?.getApplicationContext()
    if (call.method === 'getTemporaryDirectory' || call.method === 'getDocumentDirectory' ||
      call.method === 'getApplicationSupportDirectory') {
      if (context == null) {
        result.success(null)
        return
      }
      try {
        let path: string = ''
        if (call.method === 'getTemporaryDirectory') {
          path = context.cacheDir
        } else if (call.method === 'getDocumentDirectory') {
          path = PathUtils.getDataDirectory(context) ?? ''
        } else {
          path = PathUtils.getFilesDir(context) ?? ''
        }
        result.success(path.length > 0 && SJFileStorageDir.createDirectory(path) ? path : null)
      } catch (e) {
        Log.e(TAG, 'Directory lookup failed: ' + e)
        result.success(null)
      }
      return
    }
    result.notImplemented()
  }
}
