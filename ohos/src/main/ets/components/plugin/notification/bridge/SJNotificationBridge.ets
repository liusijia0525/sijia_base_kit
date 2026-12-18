export class SJNotificationBridge {
  // 桥接代理
  public static delegate: SJNotificationDelegate | null = null
}

/**
 * 桥接接口
 */
export interface SJNotificationDelegate {
  /**
   * 收到 Flutter 事件
   *
   * @param name 事件名词
   * @param info 事件内容
   */
  receiveEventFromFlutter(name: string, info: Map<Object, Object> | null): void
}
