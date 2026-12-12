import { bundleManager, common } from '@kit.AbilityKit'

/** 示例宿主的应用信息；只保存应用 Context，不持有 Ability。 */
export class PlatformInfo {
  private static applicationContext: common.ApplicationContext | null = null
  private static bundleInfo: bundleManager.BundleInfo | null = null

  static initialize(context: common.Context): void {
    PlatformInfo.applicationContext = context.getApplicationContext()
    PlatformInfo.bundleInfo = null
    try {
      PlatformInfo.bundleInfo = bundleManager.getBundleInfoForSelfSync(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION |
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_HAP_MODULE |
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_METADATA)
    } catch (_) {
      // 无法取得包信息时，仍可使用应用 Context 和约定的默认值。
    }
  }

  static isDebug(): boolean {
    return PlatformInfo.context().applicationInfo.debug === true
  }

  static appId(): string {
    return PlatformInfo.bundleInfo?.name ?? PlatformInfo.context().applicationInfo.name
  }

  static appName(): string {
    const context = PlatformInfo.context()
    const info = PlatformInfo.bundleInfo?.appInfo ?? context.applicationInfo
    try {
      if (info.labelId > 0) {
        return context.resourceManager.getStringSync(info.labelId)
      }
    } catch (_) {
      return ''
    }
    return info.label?.startsWith('$') ? '' : (info.label ?? '')
  }

  static appVersionName(): string {
    PlatformInfo.context()
    return PlatformInfo.bundleInfo?.versionName ?? '1.0.0'
  }

  static appVersionCode(): number {
    PlatformInfo.context()
    const version = PlatformInfo.bundleInfo?.versionCode
    return typeof version === 'number' && Number.isSafeInteger(version) && version >= 0 ? version : 1
  }

  static flutterVersion(): string {
    return PlatformInfo.metadataString('app_flutter_version', '1.0.0+1')
  }

  static channel(): string {
    return PlatformInfo.metadataString('app_channel', 'OHOS')
  }

  static serverEnv(): string {
    return PlatformInfo.metadataString('app_server_env', 'prod')
  }

  static appBuildUser(): string {
    return PlatformInfo.metadataString('app_build_user', '')
  }

  static appBuildBranch(): string {
    return PlatformInfo.metadataString('app_build_branch', '')
  }

  static appBuildTime(): string {
    return PlatformInfo.metadataString('app_build_time', '')
  }

  private static context(): common.ApplicationContext {
    const context = PlatformInfo.applicationContext
    if (context === null) {
      throw new Error('PlatformInfo.initialize(context) must be called before accessing app information')
    }
    return context
  }

  private static metadataString(key: string, fallback: string): string {
    const context = PlatformInfo.context()
    const modules = PlatformInfo.bundleInfo?.hapModulesInfo ?? []
    for (const module of modules) {
      for (const metadata of module.metadata ?? []) {
        if (metadata.name !== key) {
          continue
        }
        if (metadata.resource) {
          if (!metadata.resource.startsWith('$string:')) {
            return fallback
          }
          try {
            return context.resourceManager.getStringByNameSync(metadata.resource.substring('$string:'.length))
          } catch (_) {
            return fallback
          }
        }
        return typeof metadata.value === 'string' ? metadata.value : fallback
      }
    }
    return fallback
  }
}
