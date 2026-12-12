package com.sijia.flutter.sijia_base_kit.plugin.cache;

import androidx.annotation.NonNull;

import com.sijia.flutter.sijia_base_kit.SJFlutterPlugin;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * 缓存
 */
public class SJCachePlugin extends SJFlutterPlugin {
    private static final String TAG = "AndroidCache";

    /**
     * Init
     */
    public SJCachePlugin() {
        super("com.sijia.flutter/CacheMethodChannel", null);
    }

    /**
     * MethodChannel.MethodCallHandler
     */
    @Override
    public void onMethodCall(MethodCall call, @NonNull MethodChannel.Result result) {
        if ("memory_read".equals(call.method)) {
            String key = call.argument("key");
            if (key == null || key.isEmpty()) {
                result.success(null);
                return;
            }
            Object data = SJCacheManager.caches.get(key);
            result.success(data);
        } else if ("memory_save".equals(call.method)) {
            // key
            String key = call.argument("key");
            if (key == null || key.isEmpty()) {
                result.success(false);
                return;
            }
            // data
            Object data = call.argument("data");
            if (data == null) {
                result.success(false);
                return;
            }
            // save
            SJCacheManager.caches.put(key, data);
            result.success(true);
        } else if ("memory_remove".equals(call.method)) {
            // key
            String key = call.argument("key");
            if (key == null || key.isEmpty()) {
                result.success(false);
                return;
            }
            // remove
            SJCacheManager.caches.remove(key);
            result.success(true);
        } else {
            result.notImplemented();
        }
    }
}
