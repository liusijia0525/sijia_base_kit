import { SJMapParser } from 'sijia_base_kit/src/main/ets/components/utils/SJMapParser'

/** 与 iOS/Android 一样，只有有效的 userInfo 字典会更新用户状态。 */
export class UserInfo {
  private static readonly instance: UserInfo = new UserInfo()
  private values: Map<Object, Object> = new Map<Object, Object>()
  private cachedUserId: number = 0
  private cachedUserUUID: string = ''

  private constructor() {
  }

  static shared(): UserInfo {
    return UserInfo.instance
  }

  update(wrapper: Map<Object, Object> | null): void {
    const values = wrapper?.get('userInfo')
    if (!(values instanceof Map)) {
      return
    }
    const copiedValues = new Map<Object, Object>(values)
    this.values = copiedValues
    const id = SJMapParser.getInt(copiedValues, 'id') ?? 0
    this.cachedUserId = Number.isFinite(id) ? id : 0
    this.cachedUserUUID = SJMapParser.getString(copiedValues, 'public_id') ?? ''
  }

  toMap(): Map<Object, Object> {
    return new Map<Object, Object>(this.values)
  }

  userId(): string { return this.cachedUserId.toString() }
  userUUID(): string { return this.cachedUserUUID }
  userName(): string { return '' }
  userNick(): string { return SJMapParser.getString(this.values, 'nickname') ?? '' }
  userAvatar(): string { return SJMapParser.getString(this.values, 'avatar') ?? '' }
  userMobileNumber(): string { return SJMapParser.getString(this.values, 'mobile') ?? '' }
  userEmailAddress(): string { return '' }
  token(): string { return SJMapParser.getString(this.values, 'token') ?? '' }
  openid(): string { return SJMapParser.getString(this.values, 'openid') ?? '' }
  unionid(): string { return SJMapParser.getString(this.values, 'unionid') ?? '' }
}
