import { List, HashMap } from '@kit.ArkTS'
import { Log } from '@ohos/flutter_ohos'

const TAG: string = 'SJMapParser'

export class SJMapParser {
  /**
   * Record to Map
   */
  public static toMap(record: Record<string, Object>): Map<Object, Object> {
    const map = new Map<Object, Object>()
    if (record === null || typeof record !== 'object' || Array.isArray(record)) {
      return map
    }
    try {
      Object.keys(record).forEach((key: string) => {
        map.set(key, SJMapParser.toMapValue(record[key]))
      })
    } catch (e) {
      Log.e(TAG, 'toMap(), error=' + e.toString())
    }
    return map
  }

  private static toMapValue(value: Object): Object {
    if (Array.isArray(value)) {
      return value.map((item: Object) => SJMapParser.toMapValue(item))
    }
    if (value !== null && typeof value === 'object' && !(value instanceof Map)) {
      return SJMapParser.toMap(value as Record<string, Object>)
    }
    return value
  }

  /**
   * Map to Record
   */
  public static toRecord(map: Map<Object, Object>): Record<string, Object> {
    const record: Record<string, Object> = {}
    try {
      map.forEach((value: Object, key: Object) => {
        record[key.toString()] = SJMapParser.toRecordValue(value)
      })
    } catch (e) {
      Log.e(TAG, 'toRecord(), error=' + e.toString())
    }
    return record
  }

  public static toRecordValue(value: Object): Object {
    if (value instanceof Map) {
      return SJMapParser.toRecord(value)
    }
    if (value instanceof HashMap) {
      return SJHashMapParser.toRecord(value)
    }
    if (Array.isArray(value)) {
      return value.map((item: Object) => SJMapParser.toRecordValue(item))
    }
    return value
  }

  /**
   * Map to Json
   */
  public static toJson(map: Map<Object, Object>): string {
    try {
      const data = SJMapParser.toRecord(map)
      const json = JSON.stringify(data)
      return json
    } catch (e) {
      Log.e(TAG, 'toJson(), error=' + e.toString())
    }
    return ''
  }

  /**
   * Json to Map
   */
  public static parseJson(json: string): Map<Object, Object> {
    try {
      const record: Record<string, Object> = JSON.parse(json) ?? {}
      return SJMapParser.toMap(record)
    } catch (e) {
      Log.e(TAG, 'parseJson(), error=' + e.toString())
    }
    return new Map<Object, Object>()
  }

  /**
   * get string
   */
  public static getString(map: Map<Object, Object>, key: string): string | null {
    try {
      const value = map.get(key)
      if (value === undefined || value === null) {
        return null
      }
      if (typeof value === 'string') {
        return value
      }
      return value.toString()
    } catch (e) {
      Log.e(TAG, 'getString(), error=' + e.toString())
    }
    return null
  }

  /**
   * get boolean
   */
  public static getBoolean(map: Map<Object, Object>, key: string): boolean | null {
    try {
      const value = map.get(key)
      if (typeof value === 'boolean') {
        return value
      } else if (typeof value === 'number') {
        if (value === 0) {
          return false
        } else if (value === 1) {
          return true
        }
      } else if (typeof value === 'string') {
        const str = value.toLowerCase()
        if (str === 'true' || str === 'yes') {
          return true
        } else if (str === 'false' || str === 'no') {
          return false
        }
      }
    } catch (e) {
      Log.e(TAG, 'getBoolean(), error=' + e.toString())
    }
    return null
  }

  /**
   * get int
   */
  public static getInt(map: Map<Object, Object>, key: string): number | null {
    try {
      const value = map.get(key)
      if (typeof value === 'number') {
        const floorValue = Math.trunc(value)
        return floorValue
      } else if (typeof value === 'string') {
        const parseValue = parseInt(value)
        if (!isNaN(parseValue)) {
          const floorValue = Math.trunc(parseValue)
          return floorValue
        }
      }
    } catch (e) {
      Log.e(TAG, 'getInt(), error=' + e.toString())
    }
    return null
  }

  /**
   * get float
   */
  public static getFloat(map: Map<Object, Object>, key: string): number | null {
    try {
      const value = map.get(key)
      if (typeof value === 'number') {
        return value
      } else if (typeof value === 'string') {
        const parseValue = parseFloat(value)
        if (!isNaN(parseValue)) {
          return parseValue
        }
      }
    } catch (e) {
      Log.e(TAG, 'getFloat(), error=' + e.toString())
    }
    return null
  }

  /**
   * get map
   */
  public static getMap(map: Map<Object, Object>, key: string): Map<Object, Object> {
    try {
      const value = map.get(key)
      if (value instanceof Map) {
        return value
      }
    } catch (e) {
      Log.e(TAG, 'getMap(), error=' + e.toString())
    }
    return new Map<Object, Object>()
  }

  /**
   * get list
   */
  public static getArray(map: Map<Object, Object>, key: string): Array<Object> {
    try {
      const value = map.get(key)
      if (value instanceof Array) {
        return value
      }
    } catch (e) {
      Log.e(TAG, 'getArray(), error=' + e.toString())
    }
    return []
  }

  public static getList<T>(map: Map<Object, Object>, key: string): List<T> {
    let list: List<T> = new List()
    try {
      const array = SJMapParser.getArray(map, key)
      if (array.length > 0) {
        for (const item of array) {
          list.add(item as T)
        }
      }
    } catch (e) {
      Log.e(TAG, 'getList(), error=' + e.toString())
    }
    return list
  }
}

export class SJHashMapParser {
  /**
   * Map to Record
   */
  public static toRecord(map: HashMap<Object, Object>): Record<string, Object> {
    const record: Record<string, Object> = {}
    try {
      map.forEach((value, key) => {
        if (value !== undefined && value !== null && key !== undefined && key !== null) {
          if (value instanceof HashMap) {
            record[key.toString()] = SJHashMapParser.toRecord(value)
          } else {
            record[key.toString()] = SJMapParser.toRecordValue(value)
          }
        }
      })
    } catch (e) {
      Log.e('SJHashMapParser', 'toRecord(), error=' + e.toString())
    }
    return record
  }

  /**
   * Map to Json String
   */
  public static toJson(map: HashMap<Object, Object>): string {
    try {
      const data = SJHashMapParser.toRecord(map)
      const json = JSON.stringify(data)
      return json
    } catch (e) {
      Log.e('SJHashMapParser', 'toJson(), error=' + e.toString())
    }
    return ''
  }

  /**
   * get string
   */
  public static getString(map: HashMap<Object, Object>, key: string): string | null {
    try {
      const value = map.get(key)
      if (value === undefined || value === null) {
        return null
      }
      if (typeof value === 'string') {
        return value
      }
      return value.toString()
    } catch (e) {
      Log.e('SJHashMapParser', 'getString(), error=' + e.toString())
    }
    return null
  }

  /**
   * get boolean
   */
  public static getBoolean(map: HashMap<Object, Object>, key: string): boolean | null {
    try {
      const value = map.get(key)
      if (typeof value === 'boolean') {
        return value
      } else if (typeof value === 'number') {
        if (value === 0) {
          return false
        } else if (value === 1) {
          return true
        }
      } else if (typeof value === 'string') {
        const str = value.toLowerCase()
        if (str === 'true' || str === 'yes') {
          return true
        } else if (str === 'false' || str === 'no') {
          return false
        }
      }
    } catch (e) {
      Log.e('SJHashMapParser', 'getBoolean(), error=' + e.toString())
    }
    return null
  }

  /**
   * get int
   */
  public static getInt(map: HashMap<Object, Object>, key: string): number | null {
    try {
      const value = map.get(key)
      if (typeof value === 'number') {
        const floorValue = Math.trunc(value)
        return floorValue
      } else if (typeof value === 'string') {
        const parseValue = parseInt(value)
        if (!isNaN(parseValue)) {
          const floorValue = Math.trunc(parseValue)
          return floorValue
        }
      }
    } catch (e) {
      Log.e('SJHashMapParser', 'getInt(), error=' + e.toString())
    }
    return null
  }

  /**
   * get float
   */
  public static getFloat(map: HashMap<Object, Object>, key: string): number | null {
    try {
      const value = map.get(key)
      if (typeof value === 'number') {
        return value
      } else if (typeof value === 'string') {
        const parseValue = parseFloat(value)
        if (!isNaN(parseValue)) {
          return parseValue
        }
      }
    } catch (e) {
      Log.e('SJHashMapParser', 'getFloat(), error=' + e.toString())
    }
    return null
  }
}
