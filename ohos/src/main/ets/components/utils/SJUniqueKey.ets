import Utils from '@ohos.util'
import deviceInfo from '@ohos.deviceInfo'

export { SJMapParser } from './SJMapParser'

export { SJMethodParser } from './SJMethodParser'

export { SJStringUtils } from './SJStringUtils'

export { SJLogUtils as Log } from '../plugin/log/SJLogUtils'

// 延迟执行
export function delay(ms: number): Promise<void> {
  return new Promise(resolve => setTimeout(resolve, ms))
}

/**
 * 基础工具类
 */
export class SJUniqueKey {
  /**
   * UUID
   * 随机生成的字符串，同一时空下所有设备生成的UUID都不同。应用在其生命周期内可以用该标识唯一识别相同设备。
   * 应用在后台统计分析在相同设备上的应用的使用情况，该标识作为设备的唯一标识，区别其它设备。
   * 但需要注意，当应用卸载后该标识销毁。
   */
  public static uuid(entropyCache?: boolean): string {
    return Utils.generateRandomUUID(entropyCache)
  }

  /**
   * ODID
   * 同一设备上运行的同一个开发者的应用，ODID相同。
   * 同一个设备上不同开发者的应用，ODID不同。
   * 不同设备上同一个开发者的应用，ODID不同。
   * 不同设备上不同开发者的应用，ODID不同。
   */
  public static odid(): string {
    return deviceInfo.ODID
  }
}
