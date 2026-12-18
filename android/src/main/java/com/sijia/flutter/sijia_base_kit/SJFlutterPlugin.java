package com.sijia.flutter.sijia_base_kit;

import android.content.Context;
import android.util.Log;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.annotation.UiThread;

import com.sijia.flutter.sijia_base_kit.utils.InMainThread;
import com.sijia.flutter.sijia_base_kit.utils.SJExceptions;

import java.util.ArrayDeque;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;
import java.util.Queue;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.EventChannel;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * 通用 Flutter 插件：管理通道、主线程调用和订阅前的事件暂存。
 */
public class SJFlutterPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    private static final String TAG = "SJFlutterPlugin";

    // EOS 会让 Dart 异步发送最后一次 cancel。只完成这次握手，不保留旧插件或绑定。
    private static final MethodChannel.MethodCallHandler CLOSED_EVENT_HANDLER = (call, result) -> {
        if ("cancel".equals(call.method)) {
            result.success(null);
        } else {
            result.notImplemented();
        }
    };

    private final String mMethodName;
    private final String mEventName;
    // 唯一的绑定状态；引擎、通道和待发送事件均归这一轮绑定所有。
    private volatile SJChannelBinding mChannelBinding;

    public SJFlutterPlugin(String methodName, String eventName) {
        mMethodName = methodName;
        mEventName = eventName;
    }

    /**
     * 当前引擎的 Application Context；解绑后返回 null。
     */
    @Nullable
    public Context getContext() {
        SJChannelBinding binding = mChannelBinding;
        return binding == null ? null : binding.context;
    }

    /**
     * 当前引擎绑定；解绑后返回 null，与通道使用同一份绑定快照。
     */
    @Nullable
    public FlutterPluginBinding getEngineBinding() {
        SJChannelBinding binding = mChannelBinding;
        return binding == null ? null : binding.owner;
    }

    @UiThread
    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        SJChannelBinding previous = mChannelBinding;
        if (previous != null && previous.owner == binding) {
            return;
        }
        detachChannels();
        // 关闭旧通道的回调若已同步绑定新引擎，保留较晚发生的绑定。
        if (mChannelBinding != null) {
            return;
        }
        SJChannelBinding channels = new SJChannelBinding(binding);
        // 构造时取得卸载处理器也会调用子类代码，不能覆盖期间建立的新绑定。
        if (mChannelBinding != null) {
            return;
        }
        mChannelBinding = channels;
        try {
            if (channels.methodChannel != null) {
                channels.methodChannel.setMethodCallHandler(channels);
            }
            if (mChannelBinding == channels && channels.eventChannel != null) {
                channels.eventChannel.setStreamHandler(channels);
            }
        } catch (RuntimeException error) {
            // 只回滚本次失败的绑定，不清理回调中建立的新绑定。
            if (mChannelBinding == channels) {
                try {
                    detachChannels();
                } catch (RuntimeException cleanupError) {
                    if (cleanupError != error) {
                        error.addSuppressed(cleanupError);
                    }
                }
            }
            throw error;
        }
    }

    @UiThread
    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        SJChannelBinding channels = mChannelBinding;
        if (channels != null && channels.owner == binding) {
            detachChannels();
        }
    }

    private void detachChannels() {
        SJChannelBinding binding = mChannelBinding;
        mChannelBinding = null;
        if (binding != null) {
            binding.close();
        }
    }

    /**
     * 可选的卸载收尾响应，默认仍将方法报告为未实现。
     * 子类返回的处理器必须是静态实例，不能捕获插件、引擎、Context 或本轮绑定。
     */
    @Nullable
    protected MethodChannel.MethodCallHandler getDetachedMethodCallHandler() {
        return null;
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        throw new RuntimeException("子类需要重写，onMethodCall()");
    }

    // 调用 Flutter 方法

    protected void invokeMethodOfFlutter(String method, Object arguments) {
        invokeMethodOfFlutter(method, arguments, null);
    }

    protected void invokeMethodOfFlutter(String method, Object arguments, @Nullable MethodChannel.Result callback) {
        final SJChannelBinding binding = mChannelBinding;
        if (binding == null || binding.methodChannel == null) {
            return;
        }
        InMainThread.run(() -> {
            if (mChannelBinding == binding) {
                binding.methodChannel.invokeMethod(method, arguments, callback);
            }
        });
    }

    // 向 Flutter 发送事件

    protected void sendEventToFlutter(String name, Map info) {
        if (name == null || name.isEmpty()) {
            return;
        }
        Map<String, Object> event = new HashMap<>();
        event.put("name", name);
        event.put("info", info == null ? Collections.emptyMap() : info);
        sendEventToFlutter(event);
    }

    /**
     * 未订阅时暂存，订阅后按入队顺序发送；不会占用线程等待订阅。
     */
    protected void sendEventToFlutter(Map event) {
        final SJChannelBinding binding = mChannelBinding;
        if (binding == null || binding.eventChannel == null || event == null) {
            return;
        }
        synchronized (binding.eventQueue) {
            if (mChannelBinding != binding) {
                return;
            }
            // 先入队再调度，主线程事件不能越过较早入队的后台事件。
            binding.eventQueue.add(new HashMap(event));
        }
        InMainThread.run(binding::sendPendingEvents);
    }

    /**
     * 保留原入口。主线程已订阅时立即发送，但不表示 Dart 已处理事件。
     */
    protected void syncEventToFlutter(String name, Map info) {
        sendEventToFlutter(name, info);
    }

    protected void syncEventToFlutter(Map event) {
        sendEventToFlutter(event);
    }

    /**
     * 保留原入口；订阅前的暂存由统一事件队列处理。
     */
    protected void retryEventToFlutter(String name, Map info) {
        sendEventToFlutter(name, info);
    }

    protected void retryEventToFlutter(Map event) {
        sendEventToFlutter(event);
    }

    /**
     * 一轮引擎绑定独立拥有通道和事件队列，解绑时整体释放。
     * 通道、sink 和 sending 只在主线程使用；仅事件队列允许后台线程入队。
     */
    private final class SJChannelBinding implements MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
        final FlutterPluginBinding owner;
        final Context context;
        final MethodChannel methodChannel;
        final MethodChannel.MethodCallHandler detachedMethodHandler;
        final EventChannel eventChannel;
        final Queue<Map<?, ?>> eventQueue = new ArrayDeque<>();
        EventChannel.EventSink eventSink;
        boolean sending;

        SJChannelBinding(FlutterPluginBinding binding) {
            owner = binding;
            context = binding.getApplicationContext();
            methodChannel = mMethodName == null || mMethodName.isEmpty() ? null : new MethodChannel(binding.getBinaryMessenger(), mMethodName);
            eventChannel = mEventName == null || mEventName.isEmpty() ? null : new EventChannel(binding.getBinaryMessenger(), mEventName);
            detachedMethodHandler = methodChannel == null ? null : getDetachedMethodCallHandler();
        }

        @UiThread
        @Override
        public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
            // 注销通道不会取消已排队的调用，旧入口只能完成卸载响应。
            if (mChannelBinding == this) {
                SJFlutterPlugin.this.onMethodCall(call, result);
            } else if (detachedMethodHandler != null) {
                detachedMethodHandler.onMethodCall(call, result);
            } else {
                result.notImplemented();
            }
        }

        @UiThread
        @Override
        public void onListen(Object arguments, EventChannel.EventSink events) {
            SJChannelBinding current = mChannelBinding;
            if (current == this) {
                eventSink = events;
                sendPendingEvents();
            }
        }

        @UiThread
        @Override
        public void onCancel(Object arguments) {
            if (mChannelBinding == this) {
                eventSink = null;
                clearEvents();
            }
        }

        @UiThread
        void sendPendingEvents() {
            if (sending) {
                return;
            }
            sending = true;
            try {
                while (mChannelBinding == this && eventSink != null) {
                    final Map event;
                    synchronized (eventQueue) {
                        event = eventQueue.poll();
                    }
                    if (event == null) {
                        return;
                    }
                    try {
                        eventSink.success(event);
                    } catch (RuntimeException error) {
                        // 单个事件编码失败不能阻止后续生命周期或结果事件。
                        Log.e(TAG, "Failed to send event on " + mEventName, error);
                    }
                }
            } finally {
                sending = false;
            }
        }

        @UiThread
        void close() {
            EventChannel.EventSink sink = eventSink;
            eventSink = null;
            clearEvents();
            // 单项清理失败也继续关闭其它通道，最后抛出最初的异常。
            RuntimeException failure = null;
            if (methodChannel != null) {
                failure = SJExceptions.step(failure, () -> methodChannel.setMethodCallHandler(detachedMethodHandler));
            }
            if (eventChannel != null) {
                failure = SJExceptions.step(failure, () -> eventChannel.setStreamHandler(null));
                // 必须在 EOS 前安装；Dart 的 cancel 会在之后的消息中到达。
                // 新绑定可直接覆盖它，不安排迟到的注销任务，避免误删新通道。
                failure = SJExceptions.step(failure, () -> new MethodChannel(owner.getBinaryMessenger(), mEventName).setMethodCallHandler(CLOSED_EVENT_HANDLER));
            }
            if (sink != null) {
                failure = SJExceptions.step(failure, sink::endOfStream);
            }
            if (failure != null) {
                throw failure;
            }
        }

        private void clearEvents() {
            synchronized (eventQueue) {
                eventQueue.clear();
            }
        }
    }
}
