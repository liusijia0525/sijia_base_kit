package com.sijia.flutter.sijia_base_kit_example.flutter;

import com.sijia.flutter.sijia_base_kit.plugin.network.SJNetworkUtils;
import com.sijia.flutter.sijia_base_kit.plugin.notification.SJNotificationUtils;
import com.sijia.flutter.sijia_base_kit.plugin.platform_info.SJPlatformInfoUtils;

import java.util.Map;

/**
 * Invoke Method Of Flutter
 */
public class FlutterPluginHelper {

    /**
     * 网络发生变化
     *
     * @param isAvailable  当前网络是否可用
     * @param networkState 0=网络异常, 1=未知, 2=wifi , 3=蜂窝
     */
    public static void onNetworkChanged(boolean isAvailable, int networkState) {
        SJNetworkUtils.onNetworkChanged(isAvailable, networkState);
    }

    /**
     * 向 Flutter 发生通知
     *
     * @param name 通知名词
     * @param info 通知内容
     */
    public static void sendNotificationToFlutter(String name, Map info) {
        SJNotificationUtils.sendNotificationToFlutter(name, info);
    }

    /**
     * 主动通知 App 进入后台。
     */
    public static void appEnterBackground() {
        SJPlatformInfoUtils.appEnterBackground();
    }

    /**
     * 主动通知 App 返回前台。
     */
    public static void appEnterForeground() {
        SJPlatformInfoUtils.appEnterForeground();
    }
}
