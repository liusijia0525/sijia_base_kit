package com.sijia.flutter.sijia_base_kit.plugin.crash;

import android.util.Log;

import androidx.annotation.NonNull;

import com.sijia.flutter.sijia_base_kit.SJFlutterPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.crash.bridge.SJCrashBridge;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * Crash（Exception）
 */
public class SJCrashPlugin extends SJFlutterPlugin {
    private static final String TAG = "AndroidCrash";

    /**
     * Init
     */
    public SJCrashPlugin() {
        super("com.sijia.flutter/CrashMethodChannel", null);
    }

    /**
     * MethodChannel.MethodCallHandler
     */
    @Override
    public void onMethodCall(MethodCall call, @NonNull MethodChannel.Result result) {
        if ("post".equals(call.method)) {
            final String exception = call.argument("exception");
            final String stack = call.argument("stack");
            if (exception != null && stack != null) {
                if (SJCrashBridge.delegate != null) {
                    SJCrashBridge.delegate.crash(exception, stack);
                } else {
                    Log.d(TAG, exception);
                    Log.d(TAG, stack);
                }
            }
            result.success(true);
        } else {
            result.notImplemented();
        }
    }
}
