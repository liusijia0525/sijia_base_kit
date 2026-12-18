package com.sijia.flutter.sijia_base_kit.plugin.file_storage;

import android.Manifest;
import android.content.Context;
import android.os.Build;
import android.os.Environment;

import com.sijia.flutter.sijia_base_kit.utils.SJPermissionUtils;

import java.io.File;

public class SJFileStorageDir {
    private static String mStorageDir;

    /**
     * 获取存储目录：优先获取外部存储，内部存储兜底。
     */
    public static synchronized String getStorageDir(final Context context) {
        if (mStorageDir == null) {
            // Check
            if (context == null) {
                return null;
            }

            // 内部存储
            File appFilesDir = getAppFilesDir(context);
            if (appFilesDir != null) {
                mStorageDir = appFilesDir.getAbsolutePath();
                return mStorageDir;
            }

            // 外部存储
            File externalFilesDir = getExternalFilesDir(context);
            if (externalFilesDir != null) {
                mStorageDir = externalFilesDir.getAbsolutePath();
                return mStorageDir;
            }
        }
        return mStorageDir;
    }

    private static synchronized File getAppFilesDir(final Context context) {
        File dir = context.getApplicationContext().getFilesDir();
        if (dir == null) {
            dir = context.getApplicationContext().getCacheDir();
        }
        if (dir == null) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                dir = context.getApplicationContext().getDataDir();
            } else {
                dir = new File(context.getApplicationContext().getApplicationInfo().dataDir);
            }
        }
        return dir;
    }

    private static synchronized File getExternalFilesDir(final Context context) {
        if (SJPermissionUtils.hasPermissions(context, Manifest.permission.READ_EXTERNAL_STORAGE, Manifest.permission.WRITE_EXTERNAL_STORAGE)) {
            String state = Environment.getExternalStorageState();
            if (Environment.MEDIA_MOUNTED.equals(state)) {
                File externalFilesDir = context.getExternalFilesDir(null);
                if (externalFilesDir == null) {
                    externalFilesDir = context.getExternalCacheDir();
                }
                return externalFilesDir;
            }
        }
        return null;
    }
}
