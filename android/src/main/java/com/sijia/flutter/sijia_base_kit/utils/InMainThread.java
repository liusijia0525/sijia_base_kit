package com.sijia.flutter.sijia_base_kit.utils;

import android.os.Handler;
import android.os.Looper;

/**
 * 主线程运行
 */
public class InMainThread {
    /**
     * Main Handler
     */
    private static final Handler mMainHandler = new Handler(Looper.getMainLooper());

    /**
     * Run in main thread
     */
    public static synchronized void run(Runnable runnable) {
        // 如果runnable为空，则直接返回
        if (runnable == null) {
            return;
        }

        // 如果当前线程是主线程，则直接运行
        if (Looper.getMainLooper() == Looper.myLooper()) {
            runnable.run();
        } else {
            mMainHandler.post(runnable);
        }
    }

    /**
     * Async in main thread
     */
    public static synchronized void async(Runnable runnable) {
        mMainHandler.post(runnable);
    }

    /**
     * Delay in main thread
     */
    public static synchronized void delay(Runnable runnable, long delayMillis) {
        mMainHandler.postDelayed(runnable, delayMillis);
    }
}
