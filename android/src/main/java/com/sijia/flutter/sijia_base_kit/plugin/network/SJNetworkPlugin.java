package com.sijia.flutter.sijia_base_kit.plugin.network;

import androidx.annotation.NonNull;
import androidx.annotation.UiThread;

import com.sijia.flutter.sijia_base_kit.SJFlutterPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkBridge;
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkRequest;
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkResponse;
import com.sijia.flutter.sijia_base_kit.plugin.network.traffic.SJTrafficMonitor;

import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * 网络
 */
public class SJNetworkPlugin extends SJFlutterPlugin {
    private static final String TAG = "AndroidNetwork";
    private final String mPluginId = UUID.randomUUID().toString();

    /**
     * Init
     */
    public SJNetworkPlugin() {
        super("com.sijia.flutter/NetworkMethodChannel", null);
    }

    /**
     * Attached
     */
    @UiThread
    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        if (getEngineBinding() == binding) {
            return;
        }
        try {
            super.onAttachedToEngine(binding);
        } finally {
            // 安装失败时清理旧注册；清理中若已绑定其他引擎，则保留其注册。
            if (getEngineBinding() == null) {
                SJNetworkUtils.removePlugin(this);
            }
        }
        if (getEngineBinding() == binding) {
            SJNetworkUtils.addPlugin(this);
        }
    }

    /**
     * Detached
     */
    @UiThread
    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        if (getEngineBinding() != binding) {
            return;
        }
        // 先移除旧注册，避免通道关闭回调重入后误删新绑定的注册。
        SJNetworkUtils.removePlugin(this);
        super.onDetachedFromEngine(binding);
    }

    /**
     * MethodChannel.MethodCallHandler
     */
    @Override
    public void onMethodCall(MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "request": {
                if (SJNetworkBridge.delegate != null) {
                    String requestId = call.argument("requestId");
                    if (requestId != null) {
                        requestId = mPluginId + "_" + requestId;
                    }
                    SJNetworkRequest requestDO = new SJNetworkRequest(requestId, call);
                    SJNetworkBridge.delegate.request(requestDO, new SJNetworkBridge.SJNetworkResponseCallback() {
                        @Override
                        public void result(SJNetworkResponse responseDO) {
                            result.success(responseDO.toMap());
                        }
                    });
                } else {
                    result.success(SJNetworkResponse.error("NetworkBridge.delegate is null").toMap());
                }
                break;
            }
            case "cancelRequestId": {
                if (SJNetworkBridge.delegate != null) {
                    String requestId = call.argument("requestId");
                    if (requestId != null && !requestId.isEmpty()) {
                        requestId = mPluginId + "_" + requestId;
                    }
                    SJNetworkBridge.delegate.cancelRequestId(requestId);
                }
                result.success(true);
                break;
            }
            case "isAvailable": {
                if (SJNetworkBridge.delegate != null) {
                    boolean isAvailable = SJNetworkBridge.delegate.isAvailable();
                    result.success(isAvailable);
                } else {
                    result.success(true);
                }
                break;
            }
            case "networkState": {
                if (SJNetworkBridge.delegate != null) {
                    int networkState = SJNetworkBridge.delegate.networkState();
                    result.success(networkState);
                } else {
                    result.success(-1);
                }
                break;
            }
            case "getTrafficSnapshot": {
                final Map<String, Long> data = new HashMap<>();
                final SJTrafficMonitor.SJTrafficInfo traffic = SJTrafficMonitor.getTrafficSnapshot();
                if (traffic != null) {
                    data.put("uploaded", traffic.uploadedBytes);
                    data.put("downloaded", traffic.downloadedBytes);
                }
                result.success(data);
                break;
            }
            default:
                result.notImplemented();
        }
    }

    /**
     * 网络发生变化
     *
     * @param isAvailable  当前网络是否可用
     * @param networkState 0=网络异常, 1=未知, 2=wifi , 3=蜂窝
     */
    public void onNetworkChanged(boolean isAvailable, int networkState) {
        Map<String, Object> arguments = new HashMap<>();
        arguments.put("isAvailable", isAvailable);
        arguments.put("networkState", networkState);
        invokeMethodOfFlutter("onNetworkChanged", arguments);
    }
}
