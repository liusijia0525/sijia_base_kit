import { common } from '@kit.AbilityKit'
import fs from '@ohos.file.fs'
import { PathUtils } from '@ohos/flutter_ohos'

/** Application-private storage directories on HarmonyOS. */
export class SJFileStorageDir {
  static getStorageDir(context: common.Context): string | null {
    const directory = PathUtils.getFilesDir(context) || context.filesDir || context.cacheDir
    return directory.length > 0 ? directory : null
  }

  static exists(path: string): boolean {
    try {
      return fs.accessSync(path)
    } catch (_) {
      return false
    }
  }

  static createDirectory(path: string): boolean {
    if (path.length === 0) {
      return false
    }
    try {
      if (SJFileStorageDir.exists(path)) {
        return fs.statSync(path).isDirectory()
      }
      const separator = path.lastIndexOf('/')
      if (separator > 0 && !SJFileStorageDir.createDirectory(path.substring(0, separator))) {
        return false
      }
      fs.mkdirSync(path)
      return true
    } catch (_) {
      // Another caller may have created the directory in the meantime.
      try {
        return fs.statSync(path).isDirectory()
      } catch (_) {
        return false
      }
    }
  }

  static isRelativePath(path: string): boolean {
    if (path.length === 0 || path.startsWith('/') || path.includes('\\')) {
      return false
    }
    for (const segment of path.split('/')) {
      if (segment.length === 0 || segment === '.' || segment === '..') {
        return false
      }
    }
    return true
  }
}
