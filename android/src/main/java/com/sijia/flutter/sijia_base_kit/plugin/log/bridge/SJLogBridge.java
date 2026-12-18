package com.sijia.flutter.sijia_base_kit.plugin.log.bridge;

import java.util.Map;

/**
 * Log Bridge
 */
public class SJLogBridge {
    // 桥接代理
    public static SJLogDelegate delegate;

    /**
     * 桥接接口
     */
    public interface SJLogDelegate {
        /**
         * Flutter 日志
         *
         * @param logInfo 日志对象
         */
        void log(SJLogInfo logInfo);

        /**
         * Flutter 埋点
         */
        void ut(String event, Map<String, Object> extra, Map<String, Object> config);
    }
}
