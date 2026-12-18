package com.sijia.flutter.sijia_base_kit_example.base.device

import android.content.Context
import android.provider.Settings
import java.util.UUID

class DeviceInfo private constructor() {
    companion object {
        private const val PREFERENCES_FILE = "Sijia-DeviceInfo"
        private const val DEVICE_ID_KEY = "Sijia-DeviceId"

        private val processSessionId = UUID.randomUUID().toString()
        private var applicationContext: Context? = null
        private var cachedDeviceId: String? = null

        @JvmStatic
        @Synchronized
        fun initialize(context: Context) {
            applicationContext = checkNotNull(context.applicationContext) {
                "DeviceInfo requires an applicationContext"
            }
        }

        @JvmStatic
        fun sessionId(): String = processSessionId

        @JvmStatic
        @Synchronized
        fun deviceId(): String {
            val context = checkNotNull(applicationContext) {
                "DeviceInfo.initialize(context) must be called before deviceId()"
            }
            cachedDeviceId?.let { return it }

            val preferences = context.getSharedPreferences(PREFERENCES_FILE, Context.MODE_PRIVATE)
            preferences.getString(DEVICE_ID_KEY, null)?.takeIf { it.isNotBlank() }?.let {
                cachedDeviceId = it
                return it
            }

            val identifier = androidId(context) ?: UUID.randomUUID().toString()
            cachedDeviceId = identifier
            preferences.edit().putString(DEVICE_ID_KEY, identifier).apply()
            return identifier
        }

        private fun androidId(context: Context): String? {
            return try {
                Settings.Secure.getString(context.contentResolver, Settings.Secure.ANDROID_ID)
                    ?.takeIf { it.isNotBlank() }
            } catch (_: Exception) {
                null
            }
        }
    }
}
