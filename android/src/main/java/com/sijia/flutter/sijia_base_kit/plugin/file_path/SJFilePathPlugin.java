package com.sijia.flutter.sijia_base_kit.plugin.file_path;

import android.content.Context;

import androidx.annotation.NonNull;

import java.io.File;
import java.util.ArrayList;
import java.util.List;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.util.PathUtils;

import com.sijia.flutter.sijia_base_kit.SJFlutterPlugin;

/**
 * 文件路径
 */
public class SJFilePathPlugin extends SJFlutterPlugin {
    private static final String TAG = "AndroidFilePath";

    /**
     * Init
     */
    public SJFilePathPlugin() {
        super("com.sijia.flutter/FilePathMethodChannel", null);
    }

    /**
     * MethodChannel.MethodCallHandler
     */
    @Override
    public void onMethodCall(MethodCall call, @NonNull MethodChannel.Result result) {
        if ("getTemporaryDirectory".equals(call.method)) {
            String path = null;
            final Context context = getContext();
            if (context != null) {
                path = context.getCacheDir().getPath();
            }
            result.success(path);
        } else if ("getDocumentDirectory".equals(call.method)) {
            String path = null;
            final Context context = getContext();
            if (context != null) {
                path = PathUtils.getDataDirectory(context);
            }
            result.success(path);
        } else if ("getApplicationSupportDirectory".equals(call.method)) {
            String path = null;
            final Context context = getContext();
            if (context != null) {
                path = PathUtils.getFilesDir(context);
            }
            result.success(path);
        } else if ("getExternalStorageDirectory".equals(call.method)) {
            String path = null;
            final Context context = getContext();
            if (context != null) {
                final File dir = context.getExternalFilesDir(null);
                if (dir != null) {
                    path = dir.getAbsolutePath();
                }
            }
            result.success(path);
        } else if ("getExternalStorageDirectories".equals(call.method)) {
            final List<String> paths = new ArrayList<String>();
            final Context context = getContext();
            for (File dir : context.getExternalFilesDirs(null)) {
                if (dir != null) {
                    paths.add(dir.getAbsolutePath());
                }
            }
            result.success(paths);
        } else if ("getExternalCacheDirectories".equals(call.method)) {
            final List<String> paths = new ArrayList<String>();
            final Context context = getContext();
            for (File dir : context.getExternalCacheDirs()) {
                if (dir != null) {
                    paths.add(dir.getAbsolutePath());
                }
            }
            result.success(paths);
        } else if ("lookupPathForAsset".equals(call.method)) {
            result.success(new SJFlutterAssetPath(getContext()).lookupPathForAsset(
                    call.argument("flutterAssetPath"),
                    call.argument("package")));
        } else {
            result.notImplemented();
        }
    }
}
