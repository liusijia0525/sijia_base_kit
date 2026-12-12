package com.sijia.flutter.sijia_base_kit_example.flutter;

import android.app.Application;
import android.os.Build;
import android.util.Log;

import androidx.lifecycle.Lifecycle;
import androidx.lifecycle.LifecycleEventObserver;
import androidx.lifecycle.ProcessLifecycleOwner;

import com.sijia.flutter.sijia_base_kit.plugin.log.bridge.SJLogBridge;
import com.sijia.flutter.sijia_base_kit.plugin.log.bridge.SJLogInfo;
import com.sijia.flutter.sijia_base_kit.plugin.crash.bridge.SJCrashBridge;
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkBridge;
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkRequest;
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkResponse;
import com.sijia.flutter.sijia_base_kit.plugin.notification.bridge.SJNotificationBridge;
import com.sijia.flutter.sijia_base_kit.plugin.file_storage.SJFileStorageManager;
import com.sijia.flutter.sijia_base_kit.plugin.platform_info.bridge.SJPlatformInfoBridge;
import com.sijia.flutter.sijia_base_kit.utils.InMainThread;
import com.sijia.flutter.sijia_base_kit_example.base.device.DeviceInfo;
import com.sijia.flutter.sijia_base_kit_example.base.platform.PlatformInfo;
import com.sijia.flutter.sijia_base_kit_example.base.user.UserInfo;
import com.sijia.flutter.sijia_base_kit_example.utils.LogUtils;
import com.sijia.flutter.sijia_base_kit_example.utils.NetworkUtils;

import java.util.HashMap;
import java.util.Map;

import io.flutter.BuildConfig;


public class FlutterPluginSetup {
    private static final String TAG = "FlutterPluginSetup";
    // App 生命周期内只注册一次；观察者不持有 Application、Activity 或 FlutterEngine。
    private static LifecycleEventObserver mAppLifecycleObserver;

    /**
     * 初始化
     */
    public static void init(Application application) {
        setupLog(application);
        setupCrash(application);
        setupFileStorage(application);
        setupNetwork(application);
        setupNotification(application);
        setupPlatformInfo(application);
    }

    /**
     * 日志 & 埋点
     */
    private static void setupLog(Application application) {
        SJLogBridge.delegate = new SJLogBridge.SJLogDelegate() {
            @Override
            public void log(SJLogInfo logInfo) {
                // Log.d("FLog", logInfo.toString());
                if (logInfo.getLogLevel() == SJLogInfo.SJLogLevel.Debug) {
                    LogUtils.d(logInfo.msg, logInfo.extra, logInfo.tag, logInfo.tag1, logInfo.tag2, logInfo.tag3);
                } else if (logInfo.getLogLevel() == SJLogInfo.SJLogLevel.Info) {
                    LogUtils.i(logInfo.msg, logInfo.extra, logInfo.tag, logInfo.tag1, logInfo.tag2, logInfo.tag3);
                } else if (logInfo.getLogLevel() == SJLogInfo.SJLogLevel.Error) {
                    LogUtils.e(logInfo.msg, logInfo.extra, logInfo.tag, logInfo.tag1, logInfo.tag2, logInfo.tag3);
                }
            }

            @Override
            public void ut(String event, Map extra, Map config) {
                // 业务埋点
                LogUtils.d(event, extra.toString(), "sijia_base_kit", "ut", "", "");
            }
        };
    }

    /**
     * 异常
     */
    private static void setupCrash(Application application) {
        SJCrashBridge.delegate = new SJCrashBridge.SJCrashDelegate() {

            @Override
            public void crash(String exception, String stack) {
                Log.d("FCrash", exception);
                Log.d("FCrash", stack);

                // Debug不上报
                if (BuildConfig.DEBUG) {
                    return;
                }

                // 上报
                if (exception == null || exception.isEmpty()) {
                    return;
                }
                if (stack == null) {
                    stack = "";
                }
                // CrashReport.postException(8, "Flutter Exception", exception, stack, null);

                // 埋点
                // TrackUtil.trackAnalytics("flutter_crash", new HashMap<>());
            }
        };
    }

    /**
     * FileStorage
     */
    private static void setupFileStorage(Application application) {
        SJFileStorageManager.initModuleConfig(application.getApplicationContext());
    }

    /**
     * 网络
     */
    private static void setupNetwork(Application application) {
        SJNetworkBridge.delegate = new SJNetworkBridge.SJNetworkDelegate() {
            @Override
            public void request(SJNetworkRequest requestDO, SJNetworkBridge.SJNetworkResponseCallback responseCallback) {
                try {
                    SJNetworkResponse responseDO = SJNetworkResponse.data(requestDO.body);
                    responseCallback.result(responseDO);
                } catch (Exception e) {
                    e.printStackTrace();
                    responseCallback.result(SJNetworkResponse.error("接口请求异常!"));
                }
            }

            @Override
            public void cancelRequestId(String requestId) {
                Log.d(TAG, "cancelRequestId: requestId=" + requestId);
            }

            @Override
            public boolean isAvailable() {
                return NetworkUtils.isNetworkAvailable();
            }

            @Override
            public int networkState() {
                return NetworkUtils.getNetworkStatus().getType();
            }
        };
    }

    /**
     * 通知
     */
    private static void setupNotification(Application application) {
        SJNotificationBridge.delegate = new SJNotificationBridge.SJNotificationDelegate() {
            @Override
            public void receiveEventFromFlutter(String name, Map info) {
                Map<String, Object> event = new HashMap<>();
                event.put("name", name);
                if (info != null) {
                    event.put("info", info);
                }
                // XApp.sendEvent(EVENT_FLUTTER_NOTIFICATION, event);
            }
        };
    }

    /**
     * 平台信息
     */
    private static void setupPlatformInfo(Application application) {
        PlatformInfo.initialize(application);
        DeviceInfo.initialize(application);
        SJPlatformInfoBridge.delegate = new SJPlatformInfoBridge.SJPlatformInfoDelegate() {
            @Override
            public Map<Object, Object> getPlatformInfo() {
                Map<Object, Object> map = getDeviceInfo();
                map.put("isDebug", PlatformInfo.isDebug());
                map.put("sessionId", DeviceInfo.sessionId());
                map.put("deviceId", DeviceInfo.deviceId());
                map.put("appId", PlatformInfo.appId());
                map.put("appName", PlatformInfo.appName());
                map.put("appVersionName", PlatformInfo.appVersionName());
                map.put("appVersionCode", PlatformInfo.appVersionCode());
                map.put("flutterVersion", PlatformInfo.flutterVersion());
                map.put("channel", PlatformInfo.channel());
                map.put("serverEnv", PlatformInfo.serverEnv());
                map.put("appBuildUser", PlatformInfo.appBuildUser());
                map.put("appBuildBranch", PlatformInfo.appBuildBranch());
                map.put("appBuildTime", PlatformInfo.appBuildTime());
                return map;
            }

            @Override
            public Map<Object, Object> getDeviceInfo() {
                Map<Object, Object> map = new HashMap<>();
                map.put("deviceBrand", Build.BRAND != null ? Build.BRAND : "");
                map.put("deviceModel", Build.MODEL != null ? Build.MODEL : "");
                map.put("systemName", "Android");
                map.put("systemVersion", Build.VERSION.RELEASE != null ? Build.VERSION.RELEASE : "");
                return map;
            }

            @Override
            public Map<Object, Object> getUserInfo() {
                return new HashMap<>(UserInfo.shared().toMap());
            }

            @Override
            public void updateUserInfo(Map<Object, Object> info) {
                if (info == null) {
                    return;
                }
                Map<Object, Object> userInfo = new HashMap<>();
                userInfo.put("userInfo", info);
                UserInfo.shared().update(userInfo);
            }
        };

        // 监听后台事件
        InMainThread.run(() -> {
            if (mAppLifecycleObserver != null) {
                return;
            }
            Lifecycle lifecycle = ProcessLifecycleOwner.get().getLifecycle();
            LifecycleEventObserver observer = (source, event) -> {
                if (event == Lifecycle.Event.ON_START) {
                    FlutterPluginHelper.appEnterForeground();
                } else if (event == Lifecycle.Event.ON_STOP) {
                    FlutterPluginHelper.appEnterBackground();
                }
            };

            // 初始值
            try {
                // 已在前台时 addObserver 会补发 ON_START；失焦的 ON_PAUSE 不代表后台。
                mAppLifecycleObserver = observer;
                lifecycle.addObserver(observer);
                Lifecycle.State state = lifecycle.getCurrentState();
                if (state != Lifecycle.State.STARTED && state != Lifecycle.State.RESUMED) {
                    FlutterPluginHelper.appEnterBackground();
                } else {
                    FlutterPluginHelper.appEnterForeground();
                }
            } catch (RuntimeException error) {
                mAppLifecycleObserver = null;
                lifecycle.removeObserver(observer);
                throw error;
            }
        });
    }

}
