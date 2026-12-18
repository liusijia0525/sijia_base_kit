package com.sijia.flutter.sijia_base_kit.plugin.network.bridge;

import java.util.HashMap;
import java.util.Map;

import io.flutter.plugin.common.MethodCall;

/**
 * Request DO
 */
public class SJNetworkRequest {
    public String requestId;
    public String method;
    public String url;
    public Map<?, ?> body;
    public Map<?, ?> headers;
    public Map<?, ?> config;

    public SJNetworkRequest(String requestId, MethodCall call) {
        this.requestId = requestId;
        method = call.argument("method");
        url = call.argument("url");
        body = call.argument("body");
        headers = call.argument("headers");
        config = call.argument("config");

        if (body == null) {
            body = new HashMap<>();
        }
    }
}
