import { SJMapParser } from '../../../utils/SJMapParser'

/**
 * 响应回调
 */
export type SJNetworkResponseCallback = (response: SJNetworkResponse) => void

/**
 * 响应对象
 */
export class SJNetworkResponse {
  error: string = ''
  code: number = 200
  data: Map<Object, Object> = new Map()

  /**
   * Error
   */
  public static error(error: string, code: number = 0): SJNetworkResponse {
    const responseDO: SJNetworkResponse = new SJNetworkResponse()
    responseDO.error = error
    responseDO.code = code
    return responseDO
  }

  /**
   * Data
   */
  public static data(data: Map<Object, Object>): SJNetworkResponse {
    const responseDO: SJNetworkResponse = new SJNetworkResponse()
    responseDO.data = data
    return responseDO
  }

  public static json(json: string): SJNetworkResponse {
    const responseDO: SJNetworkResponse = new SJNetworkResponse()
    try {
      const record: Record<string, Object> = JSON.parse(json)
      if (record === null || typeof record !== 'object' || Array.isArray(record)) {
        return SJNetworkResponse.error('Parse json failed')
      }
      responseDO.data = SJMapParser.toMap(record)
    } catch (e) {
      responseDO.error = 'Parse json failed'
      responseDO.code = 0
    }
    return responseDO
  }

  /**
   * to Map
   */
  public toMap(): Map<Object, Object> {
    const map: Map<Object, Object> = new Map()
    if (this.error != '') {
      map.set('error', this.error)
    }
    map.set('code', this.code)
    map.set('data', this.data)
    return map
  }
}
