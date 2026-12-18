package com.sijia.flutter.sijia_base_kit.plugin.log;

import android.util.Log;

import androidx.annotation.NonNull;

import com.sijia.flutter.sijia_base_kit.SJFlutterPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.log.bridge.SJLogBridge;
import com.sijia.flutter.sijia_base_kit.plugin.log.bridge.SJLogInfo;

import java.util.Map;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * 日志
 */
public class SJLogPlugin extends SJFlutterPlugin {
    private static final String TAG = "AndroidLog";

    /**
     * Init
     */
    public SJLogPlugin() {
        super("com.sijia.flutter/LogMethodChannel", null);
    }

    /**
     * MethodChannel.MethodCallHandler
     */
    @Override
    public void onMethodCall(MethodCall call, @NonNull MethodChannel.Result result) {
        if ("nativeLog".equals(call.method)) {
            SJLogInfo logInfo = new SJLogInfo(call);
            if (SJLogBridge.delegate != null) {
                SJLogBridge.delegate.log(logInfo);
            } else {
                Log.d(TAG, logInfo.toString());
            }
            result.success(true);
        } else if ("nativeUserTrack".equals(call.method)) {
            String event = call.argument("event");
            Map<String, Object> extra = call.argument("extra");
            Map<String, Object> config = call.argument("config");
            if (SJLogBridge.delegate != null) {
                SJLogBridge.delegate.ut(event, extra, config);
            }
            result.success(true);
        } else {
            result.notImplemented();
        }
    }
}
