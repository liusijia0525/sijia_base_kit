package com.sijia.flutter.sijia_base_kit.plugin.notification.bridge;

import java.util.Map;

/**
 * Notification Bridge
 */
public class SJNotificationBridge {
    // 桥接代理
    public static SJNotificationDelegate delegate;

    /**
     * 桥接接口
     */
    public interface SJNotificationDelegate {
        /**
         * 收到 Flutter 事件
         *
         * @param name 事件名词
         * @param info 事件内容
         */
        void receiveEventFromFlutter(String name, Map<?, ?> info);
    }
}
