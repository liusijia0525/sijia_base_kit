import { AbilityAware, AbilityPluginBinding, FlutterPlugin, FlutterPluginBinding, Log } from '@ohos/flutter_ohos'
import { AirTransferPlugin } from './air_transfer/AirTransferPlugin'
import { SJCachePlugin } from './cache/SJCachePlugin'
import { SJCrashPlugin } from './crash/SJCrashPlugin'
import { SJFilePathPlugin } from './file_path/SJFilePathPlugin'
import { SJFileStoragePlugin } from './file_storage/SJFileStoragePlugin'
import { SJLogPlugin } from './log/SJLogPlugin'
import { SJNetworkPlugin } from './network/SJNetworkPlugin'
import { SJNotificationPlugin } from './notification/SJNotificationPlugin'
import { SJPlatformInfoPlugin } from './platform_info/SJPlatformInfoPlugin'

const TAG: string = 'SJFlutterPluginRegister'

/** SJFlutterPluginRegister **/
export default class SJFlutterPluginRegister implements FlutterPlugin, AbilityAware {
  private cachePlugin: SJCachePlugin = new SJCachePlugin()
  private crashPlugin: SJCrashPlugin = new SJCrashPlugin()
  private logPlugin: SJLogPlugin = new SJLogPlugin()
  private networkPlugin: SJNetworkPlugin = new SJNetworkPlugin()
  private notificationPlugin: SJNotificationPlugin = new SJNotificationPlugin()
  private filePathPlugin: SJFilePathPlugin = new SJFilePathPlugin()
  private fileStoragePlugin: SJFileStoragePlugin = new SJFileStoragePlugin()
  private platformInfoPlugin: SJPlatformInfoPlugin = new SJPlatformInfoPlugin()
  private airTransferPlugin: AirTransferPlugin = new AirTransferPlugin()

  getUniqueClassName(): string {
    return 'SJFlutterPluginRegister'
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    Log.i(TAG, 'onAttachedToEngine()')
    this.cachePlugin.onAttachedToEngine(binding)
    this.crashPlugin.onAttachedToEngine(binding)
    this.logPlugin.onAttachedToEngine(binding)
    this.networkPlugin.onAttachedToEngine(binding)
    this.notificationPlugin.onAttachedToEngine(binding)
    this.filePathPlugin.onAttachedToEngine(binding)
    this.fileStoragePlugin.onAttachedToEngine(binding)
    this.platformInfoPlugin.onAttachedToEngine(binding)
    this.airTransferPlugin.onAttachedToEngine(binding)
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    Log.i(TAG, 'onDetachedFromEngine()')
    this.cachePlugin.onDetachedFromEngine(binding)
    this.crashPlugin.onDetachedFromEngine(binding)
    this.logPlugin.onDetachedFromEngine(binding)
    this.networkPlugin.onDetachedFromEngine(binding)
    this.notificationPlugin.onDetachedFromEngine(binding)
    this.filePathPlugin.onDetachedFromEngine(binding)
    this.fileStoragePlugin.onDetachedFromEngine(binding)
    this.platformInfoPlugin.onDetachedFromEngine(binding)
    this.airTransferPlugin.onDetachedFromEngine(binding)
  }

  onAttachedToAbility(binding: AbilityPluginBinding): void {
    Log.i(TAG, 'onAttachedToAbility()')
  }

  onDetachedFromAbility(): void {
    Log.i(TAG, 'onDetachedFromAbility()')
  }
}
