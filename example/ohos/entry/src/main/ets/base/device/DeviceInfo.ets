import { common } from '@kit.AbilityKit'
import { preferences } from '@kit.ArkData'
import { util } from '@kit.ArkTS'
import deviceInfo from '@ohos.deviceInfo'

export class DeviceInfo {
  private static readonly processSessionId: string = util.generateRandomUUID()
  private static applicationContext: common.ApplicationContext | null = null
  private static cachedDeviceId: string | null = null

  static initialize(context: common.Context): void {
    DeviceInfo.applicationContext = context.getApplicationContext()
  }

  static sessionId(): string {
    return DeviceInfo.processSessionId
  }

  /** 缓存 → 偏好存储 → ODID → UUID；写盘尽力而为，不收集硬件标识。 */
  static deviceId(): string {
    const context = DeviceInfo.applicationContext
    if (context === null) {
      throw new Error('DeviceInfo.initialize(context) must be called before accessing deviceId')
    }
    if (DeviceInfo.cachedDeviceId !== null) {
      return DeviceInfo.cachedDeviceId
    }
    let store: preferences.Preferences | null = null
    try {
      store = preferences.getPreferencesSync(context, { name: 'Sijia-DeviceInfo' })
      const saved = store.getSync('Sijia-DeviceId', '')
      if (typeof saved === 'string' && saved.trim().length > 0) {
        DeviceInfo.cachedDeviceId = saved
        return saved
      }
    } catch (_) {
      // 偏好存储暂不可用时仍提供本进程稳定的标识。
    }
    let identifier: string = ''
    try {
      identifier = deviceInfo.ODID
    } catch (_) {
      // ODID 不可用时使用随机应用标识。
    }
    if (typeof identifier !== 'string' || identifier.trim().length === 0) {
      identifier = util.generateRandomUUID()
    }
    DeviceInfo.cachedDeviceId = identifier
    if (store !== null) {
      try {
        store.putSync('Sijia-DeviceId', identifier)
        store.flush().catch(() => {})
      } catch (_) {
        // 与 iOS/Android 一样，持久化失败不改变已经返回的进程内标识。
      }
    }
    return identifier
  }

  static idfv(): string | null {
    return null
  }

  static deviceBrand(): string {
    return deviceInfo.brand ?? ''
  }

  static deviceModel(): string {
    return deviceInfo.productModel ?? ''
  }

  static systemName(): string {
    return deviceInfo.distributionOSName || 'OpenHarmony'
  }

  static systemVersion(): string {
    return deviceInfo.distributionOSVersion ?? ''
  }
}
