package com.sijia.flutter.sijia_base_kit.plugin.platform_info.bridge;

import java.util.Map;

/**
 * PlatformInfo Bridge
 */
public class SJPlatformInfoBridge {
    // 桥接代理
    public static SJPlatformInfoDelegate delegate;

    /**
     * 桥接接口
     */
    public interface SJPlatformInfoDelegate {
        /**
         * 获取平台信息
         */
        Map<Object, Object> getPlatformInfo();

        /**
         * 获取设备信息
         */
        Map<Object, Object> getDeviceInfo();

        /**
         * 获取用户信息
         */
        Map<Object, Object> getUserInfo();

        /**
         * 更新用户信息
         */
        void updateUserInfo(Map<Object, Object> userInfo);
    }
}
