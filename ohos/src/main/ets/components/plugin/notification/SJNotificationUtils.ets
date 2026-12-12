import { SJNotificationPlugin } from './SJNotificationPlugin'
import { SJNotificationBridge } from './bridge/SJNotificationBridge'

/**
 * SJNotificationUtils
 */
export class SJNotificationUtils {
  private static readonly list: SJNotificationPlugin[] = new Array<SJNotificationPlugin>()

  // 添加插件
  public static addPlugin(plugin: SJNotificationPlugin): void {
    if (SJNotificationUtils.list.indexOf(plugin) < 0) {
      SJNotificationUtils.list.push(plugin)
    }
  }

  // 移除插件
  public static removePlugin(plugin: SJNotificationPlugin): void {
    const index = SJNotificationUtils.list.indexOf(plugin)
    if (index > -1) {
      SJNotificationUtils.list.splice(index, 1)
    }
  }

  /**
   * 向 Flutter 发送通知
   *
   * @param name 通知名词
   * @param info 通知内容
   */
  public static sendNotificationToFlutter(name: string, info: Map<Object, Object> | null): void {
    // Check
    if (name.trim() === '') {
      return
    }

    // 发送通知到 Flutter
    for (const plugin of SJNotificationUtils.list.slice()) {
      plugin.sendEventToFlutter(name, info)
    }

    // 发送通知到 Native
    if (SJNotificationBridge.delegate) {
      SJNotificationBridge.delegate.receiveEventFromFlutter(name, info)
    }
  }
}
