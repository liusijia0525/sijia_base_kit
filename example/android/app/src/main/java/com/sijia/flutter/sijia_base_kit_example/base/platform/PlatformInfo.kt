package com.sijia.flutter.sijia_base_kit_example.base.platform

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.os.Build
import com.sijia.flutter.sijia_base_kit_example.BuildConfig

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
        fun flutterVersion(): String = BuildConfig.FLUTTER_VERSION

        @JvmStatic
        fun channel(): String = BuildConfig.CHANNEL

        @JvmStatic
        fun serverEnv(): String = BuildConfig.SERVER_ENV

        @JvmStatic
        fun appBuildUser(): String = BuildConfig.APP_BUILD_USER

        @JvmStatic
        fun appBuildTime(): String = BuildConfig.APP_BUILD_TIME

        @JvmStatic
        fun appBuildBranch(): String = BuildConfig.APP_BUILD_BRANCH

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
    }
}
