import { SJLogInfo } from './SJLogInfo'

export class SJLogBridge {
  // 桥接代理
  public static delegate: SJLogDelegate | null = null
}

/**
 * 桥接接口
 */
export interface SJLogDelegate {
  /**
   * Flutter 日志
   *
   * @param logInfo 日志对象
   */
  log(logInfo: SJLogInfo): void

  /**
   * Flutter 埋点
   */
  ut(event: string, extra: Map<Object, Object> | null, config: Map<Object, Object> | null): void
}
