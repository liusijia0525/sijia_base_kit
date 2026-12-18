package com.sijia.flutter.sijia_base_kit.utils;

import android.os.Handler;
import android.os.Looper;
import android.os.Message;
import android.util.Log;

import androidx.annotation.NonNull;

import java.lang.ref.WeakReference;

/**
 * 异步线程
 */
public final class AsyncThread extends Thread {

    private static final String TAG = "AsyncThread";

    private volatile ThreadStatus mThreadStatus = ThreadStatus.New;
    private volatile SJThreadHandler mThreadHandler;
    private volatile ThreadListener mThreadListener;
    private final Object mSyncLock = new Object();

    public AsyncThread(String name, boolean shouldRunImmediately) {
        super(name);
        if (shouldRunImmediately) {
            start();
        }
    }

    public synchronized void setThreadListener(ThreadListener listener) {
        mThreadListener = listener;
    }

    @Override
    public void run() {
        // prepare
        Looper.prepare();

        // handler
        mThreadHandler = new SJThreadHandler(Looper.myLooper(), this);

        // started
        if (mThreadListener != null) {
            mThreadListener.onThreadStarted();
        }

        synchronized (mSyncLock) {
            mThreadStatus = ThreadStatus.Started;
            mSyncLock.notifyAll(); // 唤醒：getHandler() --> wait()
        }

        // running
        Looper.loop();

        // terminated
        if (mThreadListener != null) {
            mThreadListener.onThreadTerminated();
        }
        synchronized (mSyncLock) {
            mThreadStatus = ThreadStatus.Terminated;
            mSyncLock.notifyAll(); // 唤醒：quit() --> wait()
        }
    }

    /**
     * 等待线程创建
     */
    public void waitUntilReady() {
        synchronized (mSyncLock) {
            try {
                while (mThreadStatus == ThreadStatus.New) {
                    mSyncLock.wait(100);
                }
            } catch (InterruptedException e) {
                e.fillInStackTrace();
            }
        }
    }

    /**
     * 线程状态
     */
    public ThreadStatus getStatus() {
        final ThreadStatus status;
        synchronized (mSyncLock) {
            status = mThreadStatus;
        }
        return status;
    }

    /**
     * 获取线程处理器
     */
    public Handler getHandler() {
        return getHandler(true);
    }

    public Handler getHandler(boolean isWaitUntilReady) {
        if (isWaitUntilReady) {
            waitUntilReady();
        }
        return mThreadHandler;
    }

    /**
     * 退出线程/关闭线程
     */
    public void quit() {
        synchronized (mSyncLock) {
            try {
                if (mThreadStatus == ThreadStatus.Terminated) {
                    return;
                }

                // 停止
                mThreadStatus = ThreadStatus.Stopped;
                mThreadHandler.getLooper().quitSafely();
                Log.d(TAG, "quit: stopped");

                // 等待
                while (mThreadStatus == ThreadStatus.Stopped) {
                    mSyncLock.wait(50);
                }
                Log.d(TAG, "quit: terminated");
            } catch (InterruptedException e) {
                e.fillInStackTrace();
            }
        }
    }

    /**
     * ThreadStatus
     */
    public enum ThreadStatus {
        New(0, "未启动"),
        Started(1, "已启动"),
        Stopped(2, "已停止"),
        Terminated(3, "已释放");

        public final int code;
        public final String desc;

        ThreadStatus(int code, String desc) {
            this.code = code;
            this.desc = desc;
        }
    }

    /**
     * Thread Handler
     */
    public static class SJThreadHandler extends Handler {

        private final WeakReference<AsyncThread> mWeakThread;

        public SJThreadHandler(Looper looper, AsyncThread thread) {
            super(looper);
            mWeakThread = new WeakReference<>(thread);
        }

        @Override
        public void handleMessage(@NonNull Message msg) {
            // quit
            AsyncThread thread = mWeakThread.get();
            if (thread == null) {
                return;
            }
            if (thread.getStatus() == ThreadStatus.Stopped) {
                return;
            }

            // handle
            if (msg.obj instanceof Callback) {
                ((Callback) msg.obj).handleMessage(msg);
            }
        }
    }

    /**
     * Thread Listener
     */
    public interface ThreadListener {

        // 线程开始
        void onThreadStarted();

        // 线程结束
        void onThreadTerminated();
    }

}
