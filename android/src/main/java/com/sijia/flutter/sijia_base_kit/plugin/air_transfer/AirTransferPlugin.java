package com.sijia.flutter.sijia_base_kit.plugin.air_transfer;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.annotation.UiThread;

import com.sijia.flutter.sijia_base_kit.SJFlutterPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.air_transfer.udp.UDPBroadcastReceiver;
import com.sijia.flutter.sijia_base_kit.plugin.log.SJLogUtils;
import com.sijia.flutter.sijia_base_kit.utils.SJExceptions;

import java.util.HashMap;
import java.util.Map;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * 桥接 Flutter 的服务发现启停请求，订阅及 UDP 生命周期由接收器管理。
 */
public class AirTransferPlugin extends SJFlutterPlugin {
    private static final String TAG = "AirTransfer";
    private static final String TAG1 = "AndroidPlugin";

    // 句柄只归当前引擎使用；关闭后不能再启动，重新绑定引擎时更换句柄。
    @Nullable
    private UDPBroadcastReceiver.UDPBroadcastSubscription subscription;

    /**
     * 注册 AirTransfer 的方法通道。
     */
    public AirTransferPlugin() {
        super("com.sijia.flutter/AirTransferMethodChannel", null);
    }

    /**
     * 为本次引擎绑定取得独立句柄，旧引擎的后台任务不能复活新的订阅。
     */
    @UiThread
    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        FlutterPluginBinding previous = getEngineBinding();
        if (previous == binding) {
            return;
        }
        closeBinding(previous);
        if (getEngineBinding() != null) {
            return;
        }
        UDPBroadcastReceiver.UDPBroadcastSubscription next = UDPBroadcastReceiver.shared().createSubscription();
        if (getEngineBinding() != null) {
            next.close();
            return;
        }
        // 先准备本轮句柄，再安装方法通道；安装失败或被重入替换时只释放此句柄。
        subscription = next;
        RuntimeException failure = SJExceptions.step(null, () -> super.onAttachedToEngine(binding));
        if (subscription == next && getEngineBinding() != binding) {
            subscription = null;
            failure = SJExceptions.step(failure, next::close);
        }
        if (failure != null) {
            throw failure;
        }
    }

    /**
     * 引擎退出时委托接收器释放该句柄的全部订阅。
     */
    @UiThread
    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        if (getEngineBinding() == binding) {
            closeBinding(binding);
        }
    }

    /**
     * 先清空当前句柄，再关闭绑定及旧句柄；回调重入建立的新绑定不受旧清理影响。
     */
    private void closeBinding(@Nullable FlutterPluginBinding binding) {
        UDPBroadcastReceiver.UDPBroadcastSubscription previous = subscription;
        subscription = null;
        RuntimeException failure = null;
        if (binding != null) {
            failure = SJExceptions.step(failure, () -> super.onDetachedFromEngine(binding));
        }
        if (previous != null) {
            failure = SJExceptions.step(failure, previous::close);
        }
        if (failure != null) {
            throw failure;
        }
    }

    /**
     * 解析方法参数并转换回传格式，启动回调已由接收器切到主线程。
     */
    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        final UDPBroadcastReceiver.UDPBroadcastSubscription current = subscription;
        if ("startBroadcastReceiver".equals(call.method)) {
            SJLogUtils.d("startBroadcastReceiver", "", TAG, TAG1, "", "");
            UDPBroadcastReceiver.StartCallback callback = (ticket, started) -> {
                Map<String, Object> payload = new HashMap<>();
                payload.put("ticket", ticket);
                payload.put("started", started);
                result.success(payload);
            };
            if (current == null) {
                callback.onStarted(0, false);
            } else {
                current.start(callback);
            }
            return;
        }
        if ("stopBroadcastReceiver".equals(call.method)) {
            Object rawTicket = call.argument("ticket");
            int ticket = rawTicket instanceof Number ? ((Number) rawTicket).intValue() : 0;
            SJLogUtils.d("stopBroadcastReceiver", String.valueOf(ticket), TAG, TAG1, "", "");
            result.success(current != null && current.stop(ticket));
            return;
        }
        result.notImplemented();
    }
}
