import { SJMapParser } from '../../../utils/SJUniqueKey'

export class SJNetworkRequest {
  requestId: string = ''
  method: string = ''
  url: string = ''
  body: Map<Object, Object> = new Map()
  headers: Map<Object, Object> = new Map()
  config: Map<Object, Object> = new Map()

  /**
   * 格式化打印
   *
   * @return str
   */
  toString(): string {
    let str = ''

    // requestId
    str = str + '[requestId=' + this.requestId + ']'

    // method
    str = str + ' [method=' + this.method + ']'

    // url
    str = str + ' ' + this.url

    // body
    str = str + ' body=' + SJMapParser.toJson(this.body)

    // headers
    str = str + ' headers=' + SJMapParser.toJson(this.headers)

    // config
    str = str + ' config=' + SJMapParser.toJson(this.config)

    return str
  }
}
