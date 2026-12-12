package com.sijia.flutter.sijia_base_kit.plugin.crash.bridge;

/**
 * Crash Bridge
 */
public class SJCrashBridge {
    // 桥接代理
    public static SJCrashDelegate delegate;

    /**
     * 桥接接口
     */
    public interface SJCrashDelegate {
        /**
         * Flutter 异常
         *
         * @param exception 名称
         * @param stack     堆栈
         */
        void crash(String exception, String stack);
    }
}
