package com.sijia.flutter.sijia_base_kit.plugin.platform_info;

import androidx.annotation.NonNull;
import androidx.annotation.UiThread;

import com.sijia.flutter.sijia_base_kit.SJFlutterPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.platform_info.bridge.SJPlatformInfoBridge;

import java.util.HashMap;
import java.util.Map;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

public class SJPlatformInfoPlugin extends SJFlutterPlugin implements SJPlatformInfoUtils.Delegate {
    private static final String METHOD_CHANNEL = "com.sijia.flutter/PlatformInfoMethodChannel";
    private static final String Event_Channel = "com.sijia.flutter/PlatformInfoEventChannel";
    // 仅在主线程访问；每轮引擎绑定分别同步初始值并合并相同状态。
    private Boolean mLastAppInBackground;

    /**
     * Init
     */
    public SJPlatformInfoPlugin() {
        super(METHOD_CHANNEL, Event_Channel);
    }

    @UiThread
    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        if (getEngineBinding() == binding) {
            return;
        }
        SJPlatformInfoUtils.removePluginDelegate(this);
        mLastAppInBackground = null;
        super.onAttachedToEngine(binding);
        if (getEngineBinding() == binding) {
            // 通道建立后回放已知状态；Dart 订阅前的事件由基类暂存。
            SJPlatformInfoUtils.addPluginDelegate(this);
        }
    }

    @UiThread
    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        if (getEngineBinding() != binding) {
            return;
        }
        SJPlatformInfoUtils.removePluginDelegate(this);
        mLastAppInBackground = null;
        super.onDetachedFromEngine(binding);
    }

    @UiThread
    @Override
    public void appEnterBackground() {
        sendAppBackgroundState(true);
    }

    @UiThread
    @Override
    public void appEnterForeground() {
        sendAppBackgroundState(false);
    }

    @UiThread
    private void sendAppBackgroundState(boolean inBackground) {
        if (getEngineBinding() == null || (mLastAppInBackground != null && mLastAppInBackground == inBackground)) {
            return;
        }
        mLastAppInBackground = inBackground;
        sendEventToFlutter(inBackground ? "onEnterBackground" : "onEnterForeground", null);
    }

    /**
     * MethodChannel.MethodCallHandler
     */
    @Override
    public void onMethodCall(MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "getPlatformInfo": {
                if (SJPlatformInfoBridge.delegate != null) {
                    Map<Object, Object> map = SJPlatformInfoBridge.delegate.getPlatformInfo();
                    result.success(map);
                } else {
                    result.success(new HashMap<>());
                }
                break;
            }
            case "getDeviceInfo": {
                if (SJPlatformInfoBridge.delegate != null) {
                    Map<Object, Object> map = SJPlatformInfoBridge.delegate.getDeviceInfo();
                    result.success(map);
                } else {
                    result.success(new HashMap<>());
                }
                break;
            }
            case "getUserInfo": {
                if (SJPlatformInfoBridge.delegate != null) {
                    Map<Object, Object> map = SJPlatformInfoBridge.delegate.getUserInfo();
                    result.success(map);
                } else {
                    result.success(new HashMap<>());
                }
                break;
            }
            case "updateUserInfo": {
                if (SJPlatformInfoBridge.delegate != null && call.arguments instanceof Map) {
                    Map<Object, Object> userInfo = new HashMap<>(((Map<?, ?>) call.arguments));
                    SJPlatformInfoBridge.delegate.updateUserInfo(userInfo);
                    result.success(true);
                } else {
                    result.success(false);
                }
                break;
            }
            default:
                result.notImplemented();
        }
    }
}
