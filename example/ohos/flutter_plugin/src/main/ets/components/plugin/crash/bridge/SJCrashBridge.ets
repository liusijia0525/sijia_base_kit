export class SJCrashBridge {
  // 桥接代理
  public static delegate: SJCrashDelegate | null = null
}

/**
 * 桥接接口
 */
export interface SJCrashDelegate {

  /**
   * Flutter 异常
   */
  crash(exception: string, stack: string): void
}
