import { MethodCall } from '@ohos/flutter_ohos'
import { SJMapParser } from './SJMapParser'

export class SJMethodParser {
  /**
   * args to Json String
   */
  public static toJson(call: MethodCall): string {
    const args: Map<Object, Object> = SJMethodParser.args(call)
    return SJMapParser.toJson(args)
  }

  /**
   * 参数
   */
  public static args(call: MethodCall): Map<Object, Object> {
    if (call.args instanceof Map) {
      const args: Map<Object, Object> = call.args as Map<Object, Object>
      return args
    }
    return new Map<Object, Object>()
  }

  /**
   * get string
   */
  public static getString(call: MethodCall, key: string): string | null {
    const map: Map<Object, Object> = SJMethodParser.args(call)
    return SJMapParser.getString(map, key)
  }

  /**
   * get boolean
   */
  public static getBoolean(call: MethodCall, key: string): boolean | null {
    const map: Map<Object, Object> = SJMethodParser.args(call)
    return SJMapParser.getBoolean(map, key)
  }

  /**
   * get int
   */
  public static getInt(call: MethodCall, key: string): number | null {
    const map: Map<Object, Object> = SJMethodParser.args(call)
    return SJMapParser.getInt(map, key)
  }

  /**
   * get float
   */
  public static getFloat(call: MethodCall, key: string): number | null {
    const map: Map<Object, Object> = SJMethodParser.args(call)
    return SJMapParser.getFloat(map, key)
  }

  /**
   * get map
   */
  public static getMap(call: MethodCall, key: string): Map<Object, Object> {
    const map: Map<Object, Object> = SJMethodParser.args(call)
    return SJMapParser.getMap(map, key)
  }

  /**
   * get list
   */
  public static getArray(call: MethodCall, key: string): Array<Object> {
    const map: Map<Object, Object> = SJMethodParser.args(call)
    return SJMapParser.getArray(map, key)
  }
}
