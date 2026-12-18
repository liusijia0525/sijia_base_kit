export const WORK_DIR = 'sijia'

export const TEMP_DIR = 'sijia/cache'

export class SJFileStorageModuleConfig {
  private folderName: string = ''
  private folderMaxSize: number = 0
  private fileExpirationTime: number = 0

  constructor(name: string, folderMaxSize: number, fileExpirationTime: number) {
    // 目录名称
    if (name === '') {
      this.folderName = TEMP_DIR
    } else {
      this.folderName = name
    }

    // 目录最大存储
    if (folderMaxSize < 0) {
      this.folderMaxSize = 200 * 1024 * 1024 // 200M
    } else {
      this.folderMaxSize = folderMaxSize
    }

    // 目录文件过期时间
    if (fileExpirationTime < 0) {
      this.fileExpirationTime = 0 // Long.MAX_VALUE
    } else {
      this.fileExpirationTime = fileExpirationTime
    }
  }

  getFolderName(): string {
    return this.folderName
  }

  getFolderMaxSize(): number {
    return this.folderMaxSize
  }

  getFileExpirationTime(): number {
    return this.fileExpirationTime
  }
}
