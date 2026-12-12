import { SJNetworkPlugin } from './SJNetworkPlugin'

/**
 * SJNetworkUtils
 */
export class SJNetworkUtils {
  private static readonly list: SJNetworkPlugin[] = new Array<SJNetworkPlugin>()

  // 添加插件
  public static addPlugin(plugin: SJNetworkPlugin): void {
    if (SJNetworkUtils.list.indexOf(plugin) < 0) {
      SJNetworkUtils.list.push(plugin)
    }
  }

  // 移除插件
  public static removePlugin(plugin: SJNetworkPlugin): void {
    const index = SJNetworkUtils.list.indexOf(plugin)
    if (index > -1) {
      SJNetworkUtils.list.splice(index, 1)
    }
  }

  /**
   * 网络发生变化
   *
   * @param isAvailable  当前网络是否可用
   * @param networkState 0=网络异常, 1=未知, 2=wifi , 3=蜂窝
   */
  public static onNetworkChanged(isAvailable: boolean, networkState: number): void {
    // 发送通知到 Flutter
    for (const plugin of SJNetworkUtils.list.slice()) {
      plugin.onNetworkChanged(isAvailable, networkState)
    }
  }
}
