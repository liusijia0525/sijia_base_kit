package com.sijia.flutter.sijia_base_kit.utils;

import android.app.Activity;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;

import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

public class SJPermissionUtils {

    // 多种权限组合申请
    public static final int REQUEST_MULTI_PERMISSION_CODE = 10000;

    /**
     * 检测权限
     */
    public static boolean hasPermissions(Context context, String... permissions) {
        // Check
        if (context == null) {
            throw new IllegalArgumentException("Can't check permissions for null context");
        }

        // Always return true for SDK < M, let the system deal with the permissions
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            // DANGER ZONE!!! Changing this will break the library.
            return true;
        }

        // Check permissions
        for (String permission : permissions) {
            if (ContextCompat.checkSelfPermission(context, permission) != PackageManager.PERMISSION_GRANTED) {
                return false;
            }
        }
        return true;
    }

    public static boolean requestPermissions(Activity activity, String... permissions) {
        boolean hasPermission = hasPermissions(activity, permissions);
        if (!hasPermission) {
            ActivityCompat.requestPermissions(activity, permissions, REQUEST_MULTI_PERMISSION_CODE);
        }
        return hasPermission;
    }

}
