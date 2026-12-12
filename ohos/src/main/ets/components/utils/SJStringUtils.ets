export class SJStringUtils {
  /**
   * 空串
   */
  static isEmpty(str: string | undefined | null): boolean {
    if (str === undefined || str === null || str.trim().length === 0) {
      return true
    }
    return false
  }

  /**
   * 非空串
   */
  static isNotEmpty(str: string | undefined | null): boolean {
    return !SJStringUtils.isEmpty(str)
  }

  /**
   * 检查两个字符串是否相等
   * @param str1 字符串 1
   * @param str2 字符串 2
   * @returns 如果两个字符串相等，返回 true
   */
  static equals(str1: string | undefined | null, str2: string | undefined | null): boolean {
    return str1 === str2
  }

  /**
   * 判断字符串是否包含某个子字符串
   * @param str 原字符串
   * @param search 子字符串
   * @returns 如果包含子字符串，返回 true；否则返回 false
   */
  static contains(str: string, search: string): boolean {
    return str.indexOf(search) !== -1
  }

  /**
   * 替换字符串中的所有目标子字符串
   * @param str 原始字符串
   * @param target 需要替换的子字符串
   * @param replacement 替换的字符串
   * @returns 替换后的字符串
   */
  static replaceAll(str: string, target: string, replacement: string): string {
    return str.split(target).join(replacement)
  }

  /**
   * 将多个字符串拼接成一个
   * @param strings 要拼接的字符串数组
   * @returns 拼接后的字符串
   */
  static join(...strings: string[]): string {
    return strings.join('')
  }
}
