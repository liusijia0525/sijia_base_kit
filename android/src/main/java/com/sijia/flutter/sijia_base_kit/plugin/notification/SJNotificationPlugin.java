package com.sijia.flutter.sijia_base_kit.plugin.notification;

import androidx.annotation.NonNull;
import androidx.annotation.UiThread;

import com.sijia.flutter.sijia_base_kit.SJFlutterPlugin;

import java.util.HashMap;
import java.util.Map;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * 通知
 */
public class SJNotificationPlugin extends SJFlutterPlugin {
    private static final String TAG = "AndroidNotify";

    /**
     * Init
     */
    public SJNotificationPlugin() {
        super("com.sijia.flutter/NotificationMethodChannel", "com.sijia.flutter/NotificationEventChannel");
    }

    /**
     * Attached
     */
    @UiThread
    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        if (getEngineBinding() == binding) {
            return;
        }
        try {
            super.onAttachedToEngine(binding);
        } finally {
            // 安装失败时清理旧注册；清理中若已绑定其他引擎，则保留其注册。
            if (getEngineBinding() == null) {
                SJNotificationUtils.removePlugin(this);
            }
        }
        if (getEngineBinding() == binding) {
            SJNotificationUtils.addPlugin(this);
        }
    }

    /**
     * Detached
     */
    @UiThread
    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        if (getEngineBinding() != binding) {
            return;
        }
        // 先移除旧注册，避免通道关闭回调重入后误删新绑定的注册。
        SJNotificationUtils.removePlugin(this);
        super.onDetachedFromEngine(binding);
    }

    /**
     * MethodChannel.MethodCallHandler
     */
    @Override
    public void onMethodCall(MethodCall call, @NonNull MethodChannel.Result result) {
        if ("sendNotification".equals(call.method)) {
            String name = call.argument("name");
            Map<?, ?> info = call.argument("info");
            // Send to Flutter
            SJNotificationUtils.sendNotificationToFlutter(name, info);

            // Result
            result.success(true);
        } else {
            result.notImplemented();
        }
    }

    /**
     * 向 Flutter 发生通知
     *
     * @param name 通知名词
     * @param info 通知内容
     */
    public void sendNotificationToFlutter(String name, Map<?, ?> info) {
        if (name == null || name.isEmpty()) {
            return;
        }

        Map<String, Object> event = new HashMap<>();
        event.put("name", name);
        if (info != null) {
            event.put("info", info);
        }
        sendEventToFlutter(event);
    }
}
