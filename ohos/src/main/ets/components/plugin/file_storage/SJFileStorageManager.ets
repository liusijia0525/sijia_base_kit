import { common } from '@kit.AbilityKit'
import fs from '@ohos.file.fs'
import { SJFileStorageModuleConfig, TEMP_DIR, WORK_DIR } from './SJFileStorageModuleConfig'
import { SJFileStorageDir } from './SJFileStorageDir'
import { Log } from '@ohos/flutter_ohos'

const KB: number = 1024
const MB: number = 1024 * KB
const GB: number = 1024 * MB
const DAY: number = 24 * 60 * 60
const TAG: string = 'SJFileStorageManager'

export class SJFileStorageManager {
  private static mModuleConfig: Map<string, SJFileStorageModuleConfig> = new Map<string, SJFileStorageModuleConfig>()
  private static mDelayTimer: number | null = null
  private static mTimer: number | null = null

  static initModuleConfig(context: common.Context): void {
    SJFileStorageManager.addModuleConfig(context, new SJFileStorageModuleConfig(WORK_DIR, 1024 * MB, 0))
    SJFileStorageManager.addModuleConfig(context, new SJFileStorageModuleConfig(TEMP_DIR, 500 * MB, 30 * DAY))
    SJFileStorageManager.startTimerTask(context)
  }

  static addModuleConfig(context: common.Context, config: SJFileStorageModuleConfig): void {
    if (SJFileStorageManager.getModuleDir(context, config.getFolderName(), true) !== null) {
      SJFileStorageManager.mModuleConfig.set(config.getFolderName(), config)
    }
  }

  static startTimerTask(context: common.Context): void {
    if (SJFileStorageManager.mDelayTimer !== null || SJFileStorageManager.mTimer !== null) {
      return
    }
    SJFileStorageManager.mDelayTimer = setTimeout(() => {
      SJFileStorageManager.mDelayTimer = null
      SJFileStorageManager.clean(context)
      SJFileStorageManager.mTimer = setInterval(() => SJFileStorageManager.clean(context), 15 * 60 * 1000)
    }, 30 * 1000)
  }

  static stopTimerTask(): void {
    if (SJFileStorageManager.mDelayTimer !== null) {
      clearTimeout(SJFileStorageManager.mDelayTimer)
      SJFileStorageManager.mDelayTimer = null
    }
    if (SJFileStorageManager.mTimer !== null) {
      clearInterval(SJFileStorageManager.mTimer)
      SJFileStorageManager.mTimer = null
    }
  }

  static clean(context: common.Context): void {
    SJFileStorageManager.mModuleConfig.forEach((config) => {
      const module = SJFileStorageManager.getModuleDir(context, config.getFolderName(), false)
      if (module === null) {
        return
      }
      const files = SJFileStorageManager.getAllFilesForDirectory(module)
      files.sort((first, second) => first.modifiedTime - second.modifiedTime)
      let size = 0
      for (const file of files) {
        size += file.size
      }
      // fs.Stat.mtime and module expiration are both measured in seconds.
      const now = Date.now() / 1000
      for (const file of files) {
        const expired = config.getFileExpirationTime() > 0 && now - file.modifiedTime > config.getFileExpirationTime()
        if ((expired || size > config.getFolderMaxSize()) && SJFileStorageManager.deleteFile(file.path)) {
          size -= file.size
        }
      }
    })
  }

  static getModuleDir(context: common.Context, module: string, isMakeDirs: boolean = true): string | null {
    const root = SJFileStorageDir.getStorageDir(context)
    const relative = module.length > 0 ? module : TEMP_DIR
    if (root === null || !SJFileStorageDir.isRelativePath(relative)) {
      return null
    }
    const directory = root + '/' + relative
    if (isMakeDirs && !SJFileStorageDir.createDirectory(directory)) {
      return null
    }
    return directory
  }

  static getFileSize(path: string): number {
    let size = 0
    for (const file of SJFileStorageManager.getAllFilesForDirectory(path)) {
      size += file.size
    }
    return size
  }

  private static getAllFilesForDirectory(path: string): Array<SJFileInfo> {
    const files: SJFileInfo[] = []
    if (path.length === 0) {
      return files
    }
    try {
      // Do not recurse through links into an unrelated storage tree.
      const stat = fs.lstatSync(path)
      if (stat.isSymbolicLink()) {
        return files
      }
      if (stat.isFile()) {
        files.push(new SJFileInfo(path, stat.size, stat.mtime))
      } else if (stat.isDirectory()) {
        for (const name of fs.listFileSync(path)) {
          if (!name.startsWith('.')) {
            files.push(...SJFileStorageManager.getAllFilesForDirectory(path + '/' + name))
          }
        }
      }
    } catch (e) {
      Log.e(TAG, 'Could not inspect storage path: ' + path + ', error=' + e)
    }
    return files
  }

  static getSizeDescribed(size: number): string {
    if (size < KB) {
      return `${size}B`
    } else if (size < MB) {
      return `${(size / KB).toFixed(2)}K`
    } else if (size < GB) {
      return `${(size / MB).toFixed(2)}M`
    }
    return `${(size / GB).toFixed(2)}G`
  }

  static deleteFile(path: string): boolean {
    if (path.length === 0) {
      return false
    }
    try {
      if (!SJFileStorageDir.exists(path)) {
        return true
      }
      const stat = fs.lstatSync(path)
      if (stat.isDirectory()) {
        return false
      }
      fs.unlinkSync(path)
      return true
    } catch (_) {
      return false
    }
  }

  static deleteDir(path: string): boolean {
    if (path.length === 0) {
      return false
    }
    try {
      if (!SJFileStorageDir.exists(path)) {
        return true
      }
      const stat = fs.lstatSync(path)
      if (!stat.isDirectory() || stat.isSymbolicLink()) {
        return false
      }
      fs.rmdirSync(path)
      return true
    } catch (_) {
      return false
    }
  }
}

class SJFileInfo {
  readonly path: string
  readonly size: number
  readonly modifiedTime: number

  constructor(path: string, size: number, modifiedTime: number) {
    this.path = path
    this.size = size
    this.modifiedTime = modifiedTime
  }
}
