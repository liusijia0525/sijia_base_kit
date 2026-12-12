package com.sijia.flutter.sijia_base_kit_example.base.platform

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.res.Resources
import android.os.Build

class PlatformInfo private constructor() {
    companion object {
        @Volatile
        private var applicationContext: Context? = null

        @JvmStatic
        fun initialize(context: Context) {
            applicationContext = checkNotNull(context.applicationContext) {
                "PlatformInfo requires an applicationContext"
            }
        }

        @JvmStatic
        fun isDebug(): Boolean = context().applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0

        @JvmStatic
        fun appId(): String = context().packageName

        @JvmStatic
        fun appName(): String {
            val context = context()
            return context.applicationInfo.loadLabel(context.packageManager).toString()
        }

        @JvmStatic
        fun appVersionName(): String = packageInfo()?.versionName ?: "1.0.0"

        @JvmStatic
        @Suppress("DEPRECATION")
        fun appVersionCode(): Long {
            val info = packageInfo() ?: return 1L
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info.longVersionCode
            } else {
                info.versionCode.toLong()
            }
        }

        @JvmStatic
        fun flutterVersion(): String = metadataString("app_flutter_version", "1.0.0+1")

        @JvmStatic
        fun channel(): String = metadataString("app_channel", "ANDROID")

        @JvmStatic
        fun serverEnv(): String = metadataString("app_server_env", "prod")

        @JvmStatic
        fun appBuildUser(): String = metadataString("app_build_user", "")

        @JvmStatic
        fun appBuildBranch(): String = metadataString("app_build_branch", "")

        @JvmStatic
        fun appBuildTime(): String = metadataString("app_build_time", "")

        private fun context(): Context = checkNotNull(applicationContext) {
            "PlatformInfo.initialize(context) must be called before accessing app information"
        }

        @Suppress("DEPRECATION")
        private fun packageInfo(): PackageInfo? {
            val context = context()
            return try {
                context.packageManager.getPackageInfo(context.packageName, 0)
            } catch (_: PackageManager.NameNotFoundException) {
                null
            }
        }

        @Suppress("DEPRECATION")
        private fun metadataString(key: String, defaultValue: String): String {
            val context = context()
            val value = try {
                context.packageManager.getApplicationInfo(context.packageName, PackageManager.GET_META_DATA)
                    .metaData?.get(key)
            } catch (_: PackageManager.NameNotFoundException) {
                null
            }
            if (value is String) return value
            // android:resource="@string/..." stores a resource ID in the metadata bundle.
            if (value is Int) {
                try {
                    if (context.resources.getResourceTypeName(value) == "string") {
                        return context.resources.getString(value)
                    }
                } catch (_: Resources.NotFoundException) {
                    // Missing or non-string values use the same defaults as the Swift helper.
                }
            }
            return defaultValue
        }
    }
}
