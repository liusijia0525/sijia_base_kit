package com.sijia.flutter.sijia_base_kit.plugin.network.bridge;

/**
 * Network Bridge
 */
public class SJNetworkBridge {
    // 桥接代理
    public static SJNetworkDelegate delegate;

    /**
     * 桥接接口
     */
    public interface SJNetworkDelegate {
        /**
         * 请求网络
         *
         * @param requestDO        请求参数
         * @param responseCallback 响应回调
         */
        void request(SJNetworkRequest requestDO, SJNetworkResponseCallback responseCallback);

        /**
         * 请求网络
         *
         * @param requestId 请求ID
         */
        void cancelRequestId(String requestId);

        /**
         * 网络是否可用
         */
        boolean isAvailable();

        /**
         * 网络状态
         *
         * @return 0=网络异常, 1=未知, 2=wifi , 3=蜂窝
         */
        int networkState();
    }

    public interface SJNetworkResponseCallback {

        /**
         * 响应回调
         */
        void result(SJNetworkResponse responseDO);
    }
}
