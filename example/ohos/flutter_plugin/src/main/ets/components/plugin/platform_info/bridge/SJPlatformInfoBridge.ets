export class SJPlatformInfoBridge {
  // 桥接代理
  public static delegate: SJPlatformInfoDelegate | null = null
}

/**
 * 桥接接口
 */
export interface SJPlatformInfoDelegate {
  /**
   * 获取平台信息
   */
  getPlatformInfo(): Map<Object, Object>

  /**
   * 获取设备信息
   */
  getDeviceInfo(): Map<Object, Object>

  /**
   * 获取用户信息
   */
  getUserInfo(): Map<Object, Object>

  /**
   * 更新用户信息
   */
  updateUserInfo(userInfo: Map<Object, Object>): void

}
