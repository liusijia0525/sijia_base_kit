import { Log } from '@ohos/flutter_ohos'
import { SJLogInfo } from './bridge/SJLogInfo'
import { SJLogBridge } from './bridge/SJLogBridge'
import { SJMapParser } from '../../utils/SJMapParser'

export class SJLogUtils {
  private static readonly tag: string = 'SJLogUtils'

  /**
   * Print
   */
  private static emit(
    level: number,
    msg: string,
    extra: null | undefined | string | Map<Object, Object> | Record<string, Object>,
    tag: string,
    tag1: string = '',
    tag2: string = '',
    tag3: string = ''): void {
    const logInfo: SJLogInfo = new SJLogInfo()
    logInfo.level = level
    logInfo.tag = tag
    logInfo.tag1 = tag1
    logInfo.tag2 = tag2
    logInfo.tag3 = tag3
    logInfo.msg = msg
    if (extra === null || extra === undefined) {
      logInfo.extra = ''
    } else if (typeof extra === 'string') {
      logInfo.extra = extra
    } else if (extra instanceof Map) {
      try {
        logInfo.extra = SJMapParser.toJson(extra)
      } catch (error) {
        Log.e('SJLogUtilsError', `${logInfo.tags()} ${logInfo.msg} SJMapParser.toJson(extra) is error= ${error.toString()}`)
      }
    } else if (typeof extra === 'object') {
      try {
        logInfo.extra = JSON.stringify(extra)
      } catch (error) {
        Log.e('SJLogUtilsError', `${logInfo.tags()} ${logInfo.msg} JSON.stringify(extra) is error= ${error.toString()}`)
      }
    } else {
      logInfo.extra = `Type(${typeof extra}) is not supported.`
    }
    if (SJLogBridge.delegate != null) {
      SJLogBridge.delegate.log(logInfo)
    } else if (level === 0) {
      Log.d(SJLogUtils.tag, logInfo.toString())
    } else if (level === 1) {
      Log.i(SJLogUtils.tag, logInfo.toString())
    } else if (level === 2) {
      Log.e(SJLogUtils.tag, logInfo.toString())
    }
  }

  /**
   * Debug
   */
  public static d(
    msg: string,
    extra: null | undefined | string | Map<Object, Object> | Record<string, Object>,
    tag: string,
    tag1: string = '',
    tag2: string = '',
    tag3: string = ''): void {
    SJLogUtils.emit(0, msg, extra, tag, tag1, tag2, tag3)
  }

  /**
   * Info
   */
  public static i(
    msg: string,
    extra: null | undefined | string | Map<Object, Object> | Record<string, Object>,
    tag: string,
    tag1: string = '',
    tag2: string = '',
    tag3: string = ''): void {
    SJLogUtils.emit(1, msg, extra, tag, tag1, tag2, tag3)
  }

  /**
   * Error
   */
  public static e(
    msg: string,
    extra: null | undefined | string | Map<Object, Object> | Record<string, Object>,
    tag: string,
    tag1: string = '',
    tag2: string = '',
    tag3: string = ''): void {
    SJLogUtils.emit(2, msg, extra, tag, tag1, tag2, tag3)
  }
}
