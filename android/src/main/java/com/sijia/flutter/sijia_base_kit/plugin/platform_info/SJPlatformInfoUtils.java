package com.sijia.flutter.sijia_base_kit.plugin.platform_info;

import android.util.Log;

import androidx.annotation.NonNull;
import androidx.annotation.UiThread;

import com.sijia.flutter.sijia_base_kit.utils.InMainThread;

import java.lang.ref.WeakReference;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;

/**
 * App 前后台事件的原生分发入口，向所有已注册插件发送状态通知。
 * 本类管理代理、缓存最后一次外部状态并在注册时同步，不自行监听 App 生命周期。
 * 相同状态去重和引擎有效性检查由 SJPlatformInfoPlugin 负责。
 * 所有代理操作与回调均在主线程执行；其他线程调用时排入主线程，不等待完成。
 */
public final class SJPlatformInfoUtils {
    private static final String TAG = "SJPlatformInfoUtils";
    // 仅在主线程访问；长期保存弱引用，避免静态工具类保活插件及其引擎。
    private static final List<WeakReference<Delegate>> mDelegates = new ArrayList<>();
    // null 表示宿主尚未提供状态；即使当前没有引擎，也保存后续的外部更新。
    private static Boolean mAppInBackground;

    private SJPlatformInfoUtils() {
    }

    /**
     * 每个插件实例实现的事件接收接口，回调运行在主线程。
     */
    public interface Delegate {
        /**
         * App 进入后台，插件向所属引擎同步状态。
         */
        @UiThread
        void appEnterBackground();

        /**
         * App 返回前台，插件向所属引擎同步状态。
         */
        @UiThread
        void appEnterForeground();
    }

    /**
     * 注册插件代理，并清理已被回收的弱引用。
     * 按对象身份去重，同一实例只保留一份；每次注册同步最后一次外部状态。
     * 插件重绑后无需等待下一次前后台切换即可取得当前值。
     */
    public static void addPluginDelegate(@NonNull Delegate delegate) {
        InMainThread.run(() -> {
            boolean registered = false;
            Iterator<WeakReference<Delegate>> iterator = mDelegates.iterator();
            while (iterator.hasNext()) {
                Delegate current = iterator.next().get();
                if (current == null) {
                    iterator.remove();
                } else if (current == delegate) {
                    registered = true;
                }
            }
            if (!registered) {
                mDelegates.add(new WeakReference<>(delegate));
            }
            Boolean inBackground = mAppInBackground;
            if (inBackground != null) {
                notifyDelegate(delegate, inBackground);
            }
        });
    }

    /**
     * 引擎解绑时移除对应插件，同时清理已失效的弱引用。
     * 只影响代理注册表，正在执行的分发使用自己的快照。
     */
    public static void removePluginDelegate(@NonNull Delegate delegate) {
        InMainThread.run(() -> {
            Iterator<WeakReference<Delegate>> iterator = mDelegates.iterator();
            while (iterator.hasNext()) {
                Delegate current = iterator.next().get();
                if (current == null || current == delegate) {
                    iterator.remove();
                }
            }
        });
    }

    /**
     * 向已注册插件分发 App 进入后台的事件。
     * 宿主应依据整个 App 的生命周期调用，单个 Activity 失焦不代表进入后台。
     */
    public static void appEnterBackground() {
        dispatchAppBackground(true);
    }

    /**
     * 向已注册插件分发 App 返回前台的事件。
     * 多个宿主重复传入相同状态时，由插件合并重复通知。
     */
    public static void appEnterForeground() {
        dispatchAppBackground(false);
    }

    /**
     * 在主线程建立有效代理快照，再逐个通知。
     *
     * @param inBackground true 表示后台，false 表示前台
     */
    private static void dispatchAppBackground(boolean inBackground) {
        InMainThread.run(() -> {
            mAppInBackground = inBackground;
            List<Delegate> delegates = new ArrayList<>();
            Iterator<WeakReference<Delegate>> iterator = mDelegates.iterator();
            while (iterator.hasNext()) {
                Delegate delegate = iterator.next().get();
                if (delegate == null) {
                    iterator.remove();
                } else {
                    // 本次分发期间暂时持有强引用，保证接收方存活至回调执行。
                    delegates.add(delegate);
                }
            }
            // 派发快照允许回调中注册/解绑其它引擎，不修改正在迭代的列表。
            for (Delegate delegate : delegates) {
                if (mAppInBackground != inBackground) {
                    return;
                }
                notifyDelegate(delegate, inBackground);
            }
        });
    }

    private static void notifyDelegate(Delegate delegate, boolean inBackground) {
        try {
            if (inBackground) {
                delegate.appEnterBackground();
            } else {
                delegate.appEnterForeground();
            }
        } catch (RuntimeException error) {
            Log.e(TAG, "App lifecycle delegate failed", error);
        }
    }
}
