import { SJNetworkRequest } from './SJNetworkRequest'
import { SJNetworkResponse, SJNetworkResponseCallback } from './SJNetworkResponse'

export class SJNetworkBridge {
  // 桥接代理
  public static delegate: SJNetworkDelegate | null = null
}

/**
 * 桥接接口
 */
export interface SJNetworkDelegate {
  /**
   * 请求网络
   *
   * @param requestDO        请求参数
   * @param responseCallback 响应回调
   */
  request(requestDO: SJNetworkRequest, responseCallback: SJNetworkResponseCallback): void

  /**
   * 请求网络
   *
   * @param requestId 请求ID
   */
  cancelRequestId(requestId: string): void

  /**
   * 网络是否可用
   */
  isAvailable(): boolean

  /**
   * 网络状态
   *
   * @return 0=网络异常, 1=未知, 2=wifi , 3=蜂窝
   */
  networkState(): number
}
