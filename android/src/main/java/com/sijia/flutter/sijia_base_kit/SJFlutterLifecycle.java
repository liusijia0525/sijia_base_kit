package com.sijia.flutter.sijia_base_kit;

import android.app.Activity;
import android.content.Context;
import android.os.Looper;
import android.util.Log;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.annotation.UiThread;
import androidx.lifecycle.Lifecycle;
import androidx.lifecycle.LifecycleEventObserver;
import androidx.lifecycle.LifecycleOwner;
import androidx.lifecycle.ProcessLifecycleOwner;

import java.util.Objects;

import io.flutter.embedding.engine.plugins.FlutterPlugin.FlutterPluginBinding;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.embedding.engine.plugins.lifecycle.HiddenLifecycleReference;

/**
 * 管理当前插件的引擎、Activity 绑定及宿主生命周期。
 * 使用方在主线程转发绑定和解绑回调，并自行管理通道与业务资源。
 * Activity、Lifecycle 及引擎绑定对象仅在主线程访问。
 * Application Context、引擎绑定状态及引擎绑定身份判断可跨线程读取。
 * App 前后台来自 ProcessLifecycleOwner；宿主生命周期来自 Flutter 的 ActivityPluginBinding。
 */
public final class SJFlutterLifecycle {
    private static final String TAG = "SJFlutterLifecycle";
    // Binding
    private volatile FlutterPluginBinding mEngineBinding;
    private volatile ActivityPluginBinding mActivityBinding;
    // Activity 生命周期
    private Lifecycle mActivityLifecycle;
    private LifecycleEventObserver mActivityLifecycleObserver;
    private final ActivityLifecycleListener mActivityLifecycleListener;
    // App 后台状态
    private volatile boolean mAppInBackground = false;
    private Lifecycle mAppLifecycle;
    private LifecycleEventObserver mAppLifecycleObserver;
    private final AppBackgroundListener mAppBackgroundListener;
    private volatile boolean mHasNotifiedAppBackgroundState;

    /**
     * 构造时传入 App 前后台与 Activity 生命周期监听者；不需要的监听者传 null。
     */
    public SJFlutterLifecycle(@Nullable AppBackgroundListener appBackgroundListener, @Nullable ActivityLifecycleListener activityLifecycleListener) {
        mAppBackgroundListener = appBackgroundListener;
        mActivityLifecycleListener = activityLifecycleListener;
    }

    /**
     * 为当前引擎注册 App 生命周期观察者；重复调用不重复注册。
     */
    @UiThread
    public void addAppLifecycleObserver() {
        checkMainThread();
        final FlutterPluginBinding engineBinding = mEngineBinding;
        if (engineBinding == null || mAppLifecycleObserver != null) return;
        final Lifecycle lifecycle = ProcessLifecycleOwner.get().getLifecycle();
        if (!isCurrentEngineBinding(engineBinding) || mAppLifecycleObserver != null) return;
        LifecycleEventObserver observer = new LifecycleEventObserver() {
            @Override
            public void onStateChanged(@NonNull LifecycleOwner owner, @NonNull Lifecycle.Event event) {
                updateAppBackgroundState(engineBinding, lifecycle, this);
            }
        };
        mAppLifecycle = lifecycle;
        mAppLifecycleObserver = observer;
        try {
            lifecycle.addObserver(observer);
            updateAppBackgroundState(engineBinding, lifecycle, observer);
        } catch (RuntimeException error) {
            if (isCurrentAppLifecycleObserver(engineBinding, lifecycle, observer)) {
                cleanupAfterFailure(error, this::removeAppLifecycleObserver);
            }
            throw error;
        }
    }

    private void updateAppBackgroundState(FlutterPluginBinding engineBinding, Lifecycle lifecycle, LifecycleEventObserver observer) {
        if (!isCurrentAppLifecycleObserver(engineBinding, lifecycle, observer)) return;
        Lifecycle.State state = lifecycle.getCurrentState();
        if (isCurrentAppLifecycleObserver(engineBinding, lifecycle, observer)) {
            boolean background = !state.isAtLeast(Lifecycle.State.STARTED);
            boolean shouldNotify = !mHasNotifiedAppBackgroundState || mAppInBackground != background;
            mAppInBackground = background;
            if (shouldNotify) notifyAppBackgroundStateChanged(background);
        }
    }

    private void notifyAppBackgroundStateChanged(boolean background) {
        AppBackgroundListener listener = mAppBackgroundListener;
        if (listener == null) return;
        // 在回调前标记，保留回调中重新绑定时产生的新状态。
        mHasNotifiedAppBackgroundState = true;
        try {
            listener.onAppBackgroundStateChanged(background);
        } catch (RuntimeException error) {
            // 业务回调失败不能中断 LifecycleRegistry 的事件派发。
            Log.e(TAG, "App background listener failed", error);
        }
    }

    @UiThread
    public void removeAppLifecycleObserver() {
        checkMainThread();
        Lifecycle lifecycle = mAppLifecycle;
        LifecycleEventObserver observer = mAppLifecycleObserver;
        mAppLifecycle = null;
        mAppLifecycleObserver = null;
        mHasNotifiedAppBackgroundState = false;
        if (lifecycle != null && observer != null) lifecycle.removeObserver(observer);
    }

    @UiThread
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        checkMainThread();
        Objects.requireNonNull(binding, "binding");
        if (isCurrentEngineBinding(binding)) return;
        clearEngineBinding();
        // 移除旧观察者时可能同步绑定新引擎，保留较晚发生的绑定。
        if (mEngineBinding != null) return;
        mEngineBinding = binding;
        try {
            addAppLifecycleObserver();
        } catch (RuntimeException error) {
            if (isCurrentEngineBinding(binding)) cleanupAfterFailure(error, this::clearEngineBinding);
            throw error;
        }
    }

    @UiThread
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        checkMainThread();
        if (isCurrentEngineBinding(binding)) clearEngineBinding();
    }

    private void clearEngineBinding() {
        Lifecycle app = mAppLifecycle;
        LifecycleEventObserver appObserver = mAppLifecycleObserver;
        // 先使旧绑定和 App 观察者失效，后续仅清理快照，不触碰重入的新绑定。
        mEngineBinding = null;
        mAppLifecycle = null;
        mAppLifecycleObserver = null;
        mHasNotifiedAppBackgroundState = false;
        RuntimeException failure = null;
        try {
            clearActivityBinding();
        } catch (RuntimeException error) {
            failure = error;
        }
        try {
            if (app != null && appObserver != null) app.removeObserver(appObserver);
        } catch (RuntimeException error) {
            if (failure == null) failure = error;
            else if (failure != error) failure.addSuppressed(error);
        }
        if (failure != null) throw failure;
    }

    @UiThread
    public void onAttachedToActivity(@NonNull ActivityPluginBinding binding) {
        checkMainThread();
        Objects.requireNonNull(binding, "binding");
        final FlutterPluginBinding engineBinding = mEngineBinding;
        if (engineBinding == null || mActivityBinding == binding) return;
        clearActivityBinding();
        if (!isCurrentEngineBinding(engineBinding) || mActivityBinding != null) return;
        mActivityBinding = binding;
        LifecycleEventObserver observer = null;
        try {
            Object lifecycleRef = binding.getLifecycle();
            if (!isCurrentActivityBinding(engineBinding, binding, observer)) return;
            final Lifecycle lifecycle;
            if (lifecycleRef instanceof HiddenLifecycleReference) {
                // FlutterFragment 绑定时，这里提供的是 Fragment 的 Lifecycle。
                lifecycle = ((HiddenLifecycleReference) lifecycleRef).getLifecycle();
            } else if (lifecycleRef instanceof Lifecycle) {
                lifecycle = (Lifecycle) lifecycleRef;
            } else {
                // 自定义绑定未提供 Lifecycle 时，沿用 Activity 的 LifecycleOwner。
                Activity activity = binding.getActivity();
                if (!isCurrentActivityBinding(engineBinding, binding, observer)) return;
                if (!(activity instanceof LifecycleOwner)) return;
                lifecycle = ((LifecycleOwner) activity).getLifecycle();
            }
            if (!isCurrentActivityBinding(engineBinding, binding, observer)) return;
            Lifecycle.State state = lifecycle.getCurrentState();
            if (!isCurrentActivityBinding(engineBinding, binding, observer)) return;
            if (state == Lifecycle.State.DESTROYED) {
                clearActivityBinding();
                return;
            }
            mActivityLifecycle = lifecycle;
            observer = new LifecycleEventObserver() {
                @Override
                public void onStateChanged(@NonNull LifecycleOwner owner, @NonNull Lifecycle.Event event) {
                    if (!isCurrentActivityBinding(engineBinding, binding, this)) return;
                    notifyActivityLifecycleEvent(event);
                    if (event == Lifecycle.Event.ON_DESTROY && isCurrentActivityBinding(engineBinding, binding, this)) {
                        clearActivityBinding();
                    }
                }
            };
            mActivityLifecycleObserver = observer;
            lifecycle.addObserver(observer);
        } catch (RuntimeException error) {
            if (isCurrentActivityBinding(engineBinding, binding, observer)) {
                cleanupAfterFailure(error, this::clearActivityBinding);
            }
            throw error;
        }
    }

    private void notifyActivityLifecycleEvent(Lifecycle.Event event) {
        ActivityLifecycleListener listener = mActivityLifecycleListener;
        if (listener == null) return;
        try {
            listener.onActivityLifecycleEvent(event);
        } catch (RuntimeException error) {
            // 业务回调失败不能阻断后续生命周期事件或宿主销毁时的清理。
            Log.e(TAG, "Activity lifecycle listener failed", error);
        }
    }

    @UiThread
    public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding binding) {
        onAttachedToActivity(binding);
    }

    @UiThread
    public void onDetachedFromActivity() {
        checkMainThread();
        clearActivityBinding();
    }

    @UiThread
    public void onDetachedFromActivityForConfigChanges() {
        onDetachedFromActivity();
    }

    private void clearActivityBinding() {
        Lifecycle lifecycle = mActivityLifecycle;
        LifecycleEventObserver observer = mActivityLifecycleObserver;
        // 先摘除引用，使旧事件失效，清理后不再覆盖同步重入的新绑定。
        mActivityBinding = null;
        mActivityLifecycle = null;
        mActivityLifecycleObserver = null;
        if (lifecycle != null && observer != null) lifecycle.removeObserver(observer);
    }

    public boolean isEngineAttached() {
        return mEngineBinding != null;
    }

    @UiThread
    public boolean isActivityAttached() {
        checkMainThread();
        return mEngineBinding != null && mActivityBinding != null;
    }

    /**
     * 当前引擎的 Application Context；解绑后返回 null。
     */
    @Nullable
    public Context getContext() {
        FlutterPluginBinding binding = mEngineBinding;
        return binding == null ? null : binding.getApplicationContext();
    }

    @Nullable
    @UiThread
    public Activity getActivity() {
        checkMainThread();
        ActivityPluginBinding binding = mActivityBinding;
        return mEngineBinding == null || binding == null ? null : binding.getActivity();
    }

    @Nullable
    @UiThread
    public FlutterPluginBinding getEngineBinding() {
        checkMainThread();
        return mEngineBinding;
    }

    /**
     * Flutter 当前绑定宿主的 Lifecycle，可能来自 Activity 或 Fragment。
     */
    @Nullable
    @UiThread
    public Lifecycle getActivityLifecycle() {
        checkMainThread();
        return mActivityLifecycle;
    }

    /**
     * 使用方清理业务资源前，可先排除旧引擎的延迟解绑回调。
     */
    public boolean isCurrentEngineBinding(@Nullable FlutterPluginBinding binding) {
        return binding != null && mEngineBinding == binding;
    }

    private boolean isCurrentActivityBinding(FlutterPluginBinding engineBinding, ActivityPluginBinding binding, LifecycleEventObserver observer) {
        return isCurrentEngineBinding(engineBinding) && mActivityBinding == binding && mActivityLifecycleObserver == observer;
    }

    private boolean isCurrentAppLifecycleObserver(FlutterPluginBinding engineBinding, Lifecycle lifecycle, LifecycleEventObserver observer) {
        return isCurrentEngineBinding(engineBinding) && mAppLifecycle == lifecycle && mAppLifecycleObserver == observer;
    }

    private static void checkMainThread() {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            throw new IllegalStateException(TAG + " must be updated on the main thread.");
        }
    }

    private static void cleanupAfterFailure(RuntimeException error, Runnable cleanup) {
        try {
            cleanup.run();
        } catch (RuntimeException cleanupError) {
            if (cleanupError != error) error.addSuppressed(cleanupError);
        }
    }

    /**
     * App 前后台回调，始终在主线程执行；true 表示后台，false 表示前台。
     * 每次开始观察时同步初始状态，之后按状态变化通知。
     */
    @FunctionalInterface
    public interface AppBackgroundListener {
        @UiThread
        void onAppBackgroundStateChanged(boolean background);
    }

    /**
     * 监听 Flutter 绑定宿主的生命周期，宿主可以是 Activity 或 Fragment；回调在主线程执行。
     * getActivity() 返回宿主所属的 Activity，getActivityLifecycle() 返回绑定提供的 Lifecycle。
     * 注册时由 Lifecycle 同步到当前状态，解绑时结束观察；ON_DESTROY 回调后清理当前绑定。
     */
    @FunctionalInterface
    public interface ActivityLifecycleListener {
        @UiThread
        void onActivityLifecycleEvent(@NonNull Lifecycle.Event event);
    }

}
