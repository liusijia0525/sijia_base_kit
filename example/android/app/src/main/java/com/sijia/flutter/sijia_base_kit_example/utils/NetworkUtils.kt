package com.sijia.flutter.sijia_base_kit_example.utils

import android.app.Application
import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.util.Log
import com.sijia.flutter.sijia_base_kit_example.flutter.FlutterPluginHelper

class NetworkUtils {
    companion object {
        private const val TAG = "NetworkUtils"
        private const val DEBOUNCE_MS = 500L

        private var application: Application? = null

        private var networkAvailable: Boolean = true

        private var networkType: NetworkType = NetworkType.UNKNOWN

        private val networkThread = HandlerThread("network-utils").apply { start() }
        private val networkHandler = Handler(networkThread.looper)

        private val debouncedUpdateRunnable = Runnable {
            queryAndApplyNetworkState(notifyToFlutter = true)
        }

        @JvmStatic
        fun registerNetworkCallback(application: Application) {
            try {
                NetworkUtils.application = application
                val service = Context.CONNECTIVITY_SERVICE
                val connectivity = application.getSystemService(service) as? ConnectivityManager
                val request = NetworkRequest.Builder()
                    .addTransportType(NetworkCapabilities.TRANSPORT_CELLULAR)
                    .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
                    .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                    .build()
                val callback = MyNetworkCallback()
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    connectivity?.registerNetworkCallback(request, callback, networkHandler)
                } else {
                    connectivity?.registerNetworkCallback(request, callback)
                }
                networkHandler.post { queryAndApplyNetworkState(notifyToFlutter = false) }
            } catch (e: Exception) {
                Log.e(TAG, "registerNetworkCallback failed", e)
            }
        }

        @JvmStatic
        fun isWifiConnect(): Boolean {
            return try {
                val context = application!!
                val service = Context.CONNECTIVITY_SERVICE
                val connectivity = context.getSystemService(service) as ConnectivityManager
                val network = connectivity.activeNetwork
                val capabilities = connectivity.getNetworkCapabilities(network)
                capabilities != null && capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
            } catch (e: Exception) {
                false
            }
        }

        @JvmStatic
        fun isMobileConnect(): Boolean {
            return try {
                val context = application!!
                val service = Context.CONNECTIVITY_SERVICE
                val connectivity = context.getSystemService(service) as ConnectivityManager
                val network = connectivity.activeNetwork
                val capabilities = connectivity.getNetworkCapabilities(network)
                capabilities != null && capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)
            } catch (e: Exception) {
                false
            }
        }

        @JvmStatic
        fun isNetworkAvailable(): Boolean {
            return networkAvailable
        }

        @JvmStatic
        fun getNetworkStatus(): NetworkType {
            return networkType
        }

        @JvmStatic
        fun getNetworkStatusString(type: NetworkType): String {
            // 0 异常，1 未知， 2 wifi， 3 蜂窝
            return when (type) {
                NetworkType.UNAVAILABLE -> "不可用"
                NetworkType.WIFI -> "WiFi"
                NetworkType.CELLULAR -> "蜂窝"
                else -> "未知"
            }
        }

        private fun scheduleDebouncedNetworkUpdate() {
            networkHandler.removeCallbacks(debouncedUpdateRunnable)
            networkHandler.postDelayed(debouncedUpdateRunnable, DEBOUNCE_MS)
        }

        @Synchronized
        private fun queryAndApplyNetworkState(notifyToFlutter: Boolean) {
            try {
                val (newAvailable, newType) = readActiveNetworkState()
                if (newType == networkType && newAvailable == networkAvailable) {
                    return
                }
                networkAvailable = newAvailable
                networkType = newType

                LogUtils.i(
                    "onNetworkChanged",
                    hashMapOf(
                        "networkAvailable" to newAvailable,
                        "networkStatus" to getNetworkStatusString(newType),
                    ),
                    "NetworkStatus", "", "", "",
                )

                if (notifyToFlutter) {
                    val available = newAvailable
                    val type = newType.type
                    FlutterPluginHelper.onNetworkChanged(available, type)
                }
            } catch (e: Exception) {
                Log.e(TAG, "queryAndApplyNetworkState failed", e)
            }
        }

        private fun readActiveNetworkState(): Pair<Boolean, NetworkType> {
            val context = application!!
            val connectivity = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val activeNetwork = connectivity.activeNetwork ?: return false to NetworkType.UNAVAILABLE
            val networkCapabilities = connectivity.getNetworkCapabilities(activeNetwork)
                ?: return false to NetworkType.UNAVAILABLE
            if (!networkCapabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)) {
                return false to NetworkType.UNAVAILABLE
            }
            return when {
                networkCapabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) ->
                    true to NetworkType.CELLULAR
                networkCapabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ->
                    true to NetworkType.WIFI
                else -> true to NetworkType.UNKNOWN
            }
        }
    }

    class MyNetworkCallback : ConnectivityManager.NetworkCallback() {
        private fun enqueueUpdate() {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                scheduleDebouncedNetworkUpdate()
            } else {
                networkHandler.post { scheduleDebouncedNetworkUpdate() }
            }
        }

        override fun onAvailable(network: Network) {
            LogUtils.d("onAvailable", null, "NetworkStatus", "", "", "")
            enqueueUpdate()
        }

        override fun onLost(network: Network) {
            LogUtils.d("onLost", null, "NetworkStatus", "", "", "")
            enqueueUpdate()
        }

        override fun onCapabilitiesChanged(network: Network, capabilities: NetworkCapabilities) {
            enqueueUpdate()
        }
    }

    // 0 异常，1 未知， 2 wifi， 3 蜂窝
    enum class NetworkType(val type: Int) {
        UNAVAILABLE(0), UNKNOWN(1), WIFI(2), CELLULAR(3),
    }
}
