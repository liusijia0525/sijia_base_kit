package com.sijia.flutter.sijia_base_kit.plugin.file_storage;

import static com.sijia.flutter.sijia_base_kit.plugin.file_storage.SJFileStorageModuleConfig.Temp_DIR;
import static com.sijia.flutter.sijia_base_kit.plugin.file_storage.SJFileStorageModuleConfig.WORK_DIR;

import android.content.Context;

import androidx.annotation.NonNull;

import com.sijia.flutter.sijia_base_kit.SJFlutterPlugin;

import java.io.File;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * 文件存储
 */
public class SJFileStoragePlugin extends SJFlutterPlugin {
    private static final String TAG = "AndroidFileStorage";
    public SJFileStoragePlugin() {
        super("com.sijia.flutter/FileStorageMethodChannel", null);
    }

    @Override
    public void onMethodCall(MethodCall call, @NonNull MethodChannel.Result result) {
        Context context = getContext();
        if ("getStorageDir".equals(call.method)) {
            result.success(context == null ? null : SJFileStorageManager.getModuleDir(context, WORK_DIR, true));
            return;
        }
        if ("getTempDir".equals(call.method)) {
            result.success(context == null ? null : SJFileStorageManager.getModuleDir(context, Temp_DIR, true));
            return;
        }
        if ("createDirAtPath".equals(call.method)) {
            String path = call.argument("path");
            if (path == null || path.isEmpty()) {
                result.success(false);
                return;
            }
            File directory = new File(path);
            if (directory.isDirectory()) {
                result.success(true);
                return;
            }
            result.success(directory.mkdirs());
            return;
        }
        result.notImplemented();
    }
}
