import { SJStringUtils } from "../../../utils/SJStringUtils"

export class SJLogInfo {
  // 必须, 日志级别
  level: number = 0
  // 必须，模块名称
  tag: string = ''
  // 可选，标签1
  tag1: string = ''
  // 可选，标签2
  tag2: string = ''
  // 可选，标签3
  tag3: string = ''
  // 必须，内容
  msg: string = ''
  // 可选，扩展信息
  extra: string = ''

  /**
   * Log Level
   *
   * @return enum
   */
  getLogLevel(): SJLogLevel {
    if (this.level === 1) {
      return SJLogLevel.Info
    } else if (this.level === 2) {
      return SJLogLevel.Error
    }
    return SJLogLevel.Debug
  }

  /**
   * 格式化打印
   *
   * @return str
   */
  toString(): string {
    let str = ''

    // level
    if (this.level === 0) {
      str += '[Debug]'
    } else if (this.level === 1) {
      str = '[Info]'
    } else if (this.level === 2) {
      str = '[Error]'
    }

    // tag & tag1 & tag2 & tag3
    str += this.tags()

    // msg
    str += ` ${this.msg}`

    // extra
    if (SJStringUtils.isNotEmpty(this.extra)) {
      str += `, extra= ${this.extra}`
    }

    return str
  }

  tags(): string {
    let str = ''
    // tag & tag1 & tag2 & tag3
    str += `[${this.tag}]`
    if (SJStringUtils.isNotEmpty(this.tag1)) {
      str += `[${this.tag1}]`
      if (SJStringUtils.isNotEmpty(this.tag2)) {
        str += `[${this.tag2}]`
        if (SJStringUtils.isNotEmpty(this.tag3)) {
          str += `[${this.tag3}]`
        }
      }
    }
    return str
  }
}

export enum SJLogLevel {
  Debug = 0,
  Info = 1,
  Error = 2
}
