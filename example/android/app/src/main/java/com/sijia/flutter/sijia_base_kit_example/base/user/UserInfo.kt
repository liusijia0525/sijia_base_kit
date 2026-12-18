package com.sijia.flutter.sijia_base_kit_example.base.user

import com.sijia.flutter.sijia_base_kit.utils.SJMapParser

class UserInfo private constructor() {
    companion object {
        private val mSharedInstance: UserInfo by lazy { UserInfo() }

        @JvmStatic
        fun shared(): UserInfo = mSharedInstance
    }

    private val map: MutableMap<Any?, Any?> = hashMapOf()
    private var cachedUserId: Long = 0
    private var cachedUserUUID: String = ""

    /**
     * 只接受有效的 userInfo 字典；空字典清空，缺失或无效值不更新。
     */
    fun update(userInfo: Map<*, *>?) {
        val values = userInfo?.get("userInfo") as? Map<*, *> ?: return
        val copiedValues = HashMap<Any?, Any?>(values)
        map.clear()
        map.putAll(copiedValues)
        cachedUserId = SJMapParser.getLong(map, "id", 0)
        cachedUserUUID = SJMapParser.getString(map, "public_id", "")
    }

    fun toMap(): Map<Any?, Any?> = map

    fun userId(): String = cachedUserId.toString()

    fun userUUID(): String = cachedUserUUID

    fun userName(): String = ""

    fun userNick(): String = SJMapParser.getString(map, "nickname", "")

    fun userAvatar(): String = SJMapParser.getString(map, "avatar", "")

    fun userMobileNumber(): String = SJMapParser.getString(map, "mobile", "")

    fun userEmailAddress(): String = ""

    fun token(): String = SJMapParser.getString(map, "token", "")

    fun openid(): String = SJMapParser.getString(map, "openid", "")

    fun unionid(): String = SJMapParser.getString(map, "unionid", "")
}
