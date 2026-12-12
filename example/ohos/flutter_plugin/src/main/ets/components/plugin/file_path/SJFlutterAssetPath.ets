import { common } from '@kit.AbilityKit'
import fs from '@ohos.file.fs'
import { FlutterInjector, Log } from '@ohos/flutter_ohos'
import { SJFileStorageDir } from '../file_storage/SJFileStorageDir'

const TAG: string = 'HarmonyAssetPath'

/** 查找 Flutter 资源的本地路径；HAP 内的资源提取到缓存后返回绝对路径。 */
export class SJFlutterAssetPath {
  private readonly context: common.Context | null

  constructor(context: common.Context | null) {
    this.context = context
  }

  /** 资源不存在或提取失败时返回空字符串。 */
  lookupPathForAsset(flutterAssetPath: string, packageName: string = ''): string {
    const context = this.context
    if (context == null || !SJFileStorageDir.isRelativePath(flutterAssetPath)) {
      return ''
    }
    let temporaryPath: string = ''
    try {
      const loader = FlutterInjector.getInstance().getFlutterLoader()
      const key = packageName.length > 0
        ? loader.getLookupKeyForAsset(flutterAssetPath, packageName)
        : loader.getLookupKeyForAsset(flutterAssetPath)
      if (key == null || !SJFileStorageDir.isRelativePath(key) || context.cacheDir.length === 0) {
        return ''
      }
      // Assets inside a HAP are raw resources, not directly accessible file paths.
      // Read the source on every lookup so stale extracted files never hide missing/updated assets.
      const content = context.resourceManager.getRawFileContentSync(key)
      const path = context.cacheDir + '/sijia/asset_lookup/' + key
      if (!SJFileStorageDir.createDirectory(path.substring(0, path.lastIndexOf('/')))) {
        return ''
      }
      temporaryPath = path + '.tmp'
      const file = fs.openSync(temporaryPath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC)
      try {
        const buffer = content.buffer.slice(content.byteOffset, content.byteOffset + content.byteLength)
        let written = 0
        while (written < buffer.byteLength) {
          const count = fs.writeSync(file.fd, buffer.slice(written))
          if (count <= 0) {
            throw new Error('Could not write extracted asset')
          }
          written += count
        }
      } finally {
        fs.closeSync(file)
      }
      fs.renameSync(temporaryPath, path)
      return path
    } catch (e) {
      if (temporaryPath.length > 0) {
        try {
          if (fs.accessSync(temporaryPath)) {
            fs.unlinkSync(temporaryPath)
          }
        } catch (_) {
        }
      }
      Log.e(TAG, 'lookupPathForAsset failed, asset=' + flutterAssetPath + ', error=' + e)
      return ''
    }
  }
}
