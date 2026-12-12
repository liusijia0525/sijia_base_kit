package com.sijia.flutter.sijia_base_kit_example.deep_test;

import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;

import com.sijia.flutter.sijia_base_kit.plugin.cache.SJCacheManager;
import com.sijia.flutter.sijia_base_kit.plugin.crash.bridge.SJCrashBridge;
import com.sijia.flutter.sijia_base_kit.plugin.log.bridge.SJLogBridge;
import com.sijia.flutter.sijia_base_kit.plugin.log.bridge.SJLogInfo;
import com.sijia.flutter.sijia_base_kit.plugin.network.SJNetworkUtils;
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkBridge;
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkRequest;
import com.sijia.flutter.sijia_base_kit.plugin.network.bridge.SJNetworkResponse;
import com.sijia.flutter.sijia_base_kit.plugin.notification.SJNotificationUtils;
import com.sijia.flutter.sijia_base_kit.plugin.notification.bridge.SJNotificationBridge;
import com.sijia.flutter.sijia_base_kit.utils.SJJsonToMap;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicInteger;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

import static com.sijia.flutter.sijia_base_kit_example.deep_test.DeepTestHost.values;

/** Observes native callbacks and performs the suite's loopback HTTP requests. */
final class PackageProbe {
    private final Handler main = new Handler(Looper.getMainLooper());
    private final ExecutorService io = Executors.newFixedThreadPool(4);
    private final Map<String, HttpWork> requests = new ConcurrentHashMap<>();
    private final Map<String, MethodChannel.Result> childResults = new ConcurrentHashMap<>();
    private final List<Map<String, Object>> history = new ArrayList<>();
    private final AtomicInteger connections = new AtomicInteger();
    private final AtomicInteger connectionStarted = new AtomicInteger();
    private final AtomicInteger connectionClosed = new AtomicInteger();
    private final SJNetworkBridge.SJNetworkDelegate originalNetwork;
    private final SJLogBridge.SJLogDelegate originalLog;
    private final SJCrashBridge.SJCrashDelegate originalCrash;
    private final SJNotificationBridge.SJNotificationDelegate originalNotification;
    private volatile String networkMode = "http";
    private volatile boolean configured;

    PackageProbe() {
        originalNetwork = SJNetworkBridge.delegate;
        originalLog = SJLogBridge.delegate;
        originalCrash = SJCrashBridge.delegate;
        originalNotification = SJNotificationBridge.delegate;
    }

    private static Object copy(Object value) {
        if (value instanceof Map) {
            Map<Object, Object> out = new LinkedHashMap<>();
            for (Map.Entry<?, ?> entry : ((Map<?, ?>) value).entrySet()) {
                out.put(entry.getKey(), copy(entry.getValue()));
            }
            return out;
        }
        if (value instanceof List) {
            List<Object> out = new ArrayList<>();
            for (Object item : (List<?>) value) out.add(copy(item));
            return out;
        }
        if (value instanceof byte[]) return ((byte[]) value).clone();
        return value;
    }

    private synchronized void record(String kind, Map<String, Object> value) {
        Map<String, Object> entry = new LinkedHashMap<>(value);
        entry.put("kind", kind);
        entry.put("elapsedRealtimeMs", SystemClock.elapsedRealtime());
        history.add(entry);
    }

    private final SJNetworkBridge.SJNetworkDelegate network = new SJNetworkBridge.SJNetworkDelegate() {
        @Override public void request(SJNetworkRequest request, SJNetworkBridge.SJNetworkResponseCallback callback) {
            record("request", values("requestId", request.requestId, "method", request.method,
                    "url", request.url, "body", copy(request.body), "headers", copy(request.headers), "config", copy(request.config)));
            String mode = networkMode;
            if ("throw".equals(mode)) {
                throw new IllegalStateException("deep-test deliberate delegate exception");
            }
            HttpWork work = new HttpWork(request, callback, "duplicate".equals(mode));
            requests.put(request.requestId, work);
            work.future = io.submit(work);
        }
        @Override public void cancelRequestId(String requestId) {
            HttpWork work = requests.get(requestId);
            record("cancel", values("requestId", requestId, "matched", work != null));
            if (work != null) {
                work.cancel();
            }
        }
        @Override public boolean isAvailable() {
            return originalNetwork != null && originalNetwork.isAvailable();
        }
        @Override public int networkState() {
            return originalNetwork == null ? 1 : originalNetwork.networkState();
        }
    };

    private void configure() {
        if (configured) return;
        configured = true;
        SJNetworkBridge.delegate = network;
        SJLogBridge.delegate = new SJLogBridge.SJLogDelegate() {
            @Override public void log(SJLogInfo info) {
                record("log", values("level", info.getLogLevel().value, "tag", info.tag, "tag1", info.tag1,
                        "tag2", info.tag2, "tag3", info.tag3, "msg", info.msg, "extra", info.extra));
                if (originalLog != null) originalLog.log(info);
            }
            @Override public void ut(String event, Map<String, Object> extra, Map<String, Object> config) {
                record("ut", values("event", event, "extra", copy(extra), "config", copy(config)));
                if (originalLog != null) originalLog.ut(event, extra, config);
            }
        };
        SJCrashBridge.delegate = (exception, stack) -> {
            record("crash", values("exception", exception, "stack", stack));
            if (originalCrash != null) originalCrash.crash(exception, stack);
        };
        SJNotificationBridge.delegate = (name, info) -> {
            record("notification", values("name", name, "info", copy(info)));
            if (originalNotification != null) originalNotification.receiveEventFromFlutter(name, info);
        };
    }

    synchronized Map<String, Object> snapshot() {
        return values("configured", configured, "networkDelegateConfigured", SJNetworkBridge.delegate == network,
                "networkMode", networkMode, "networkPending", requests.size(), "httpConnectionsActive", connections.get(),
                "httpConnectionsStarted", connectionStarted.get(), "httpConnectionsClosed", connectionClosed.get(),
                "cacheEntries", SJCacheManager.caches.size(), "history", new ArrayList<>(history),
                "physicalNetworkWasChanged", false, "platformUserDelegate", "unchanged normal example delegate");
    }

    boolean onMethodCall(MethodCall call, MethodChannel.Result result) {
        switch (call.method) {
            case "probe.configure":
                configure();
                result.success(snapshot());
                return true;
            case "probe.physicalNetwork":
                result.success(values("available", network.isAvailable(),
                        "state", network.networkState(), "physicalNetworkWasChanged", false));
                return true;
            case "probe.emitNetworkEvent": {
                Boolean available = call.argument("available");
                Number state = call.argument("state");
                record("injectedNetworkEvent", values("available", available, "state", state, "physicalNetworkWasChanged", false));
                SJNetworkUtils.onNetworkChanged(Boolean.TRUE.equals(available), state == null ? 1 : state.intValue());
                result.success(true);
                return true;
            }
            case "probe.networkMode":
                networkMode = String.valueOf(call.<Object>argument("mode"));
                result.success(true);
                return true;
            case "probe.networkDelegate":
                SJNetworkBridge.delegate = Boolean.TRUE.equals(call.argument("enabled")) ? network : null;
                result.success(true);
                return true;
            case "probe.jsonNullConversion": {
                try {
                    Map<String, Object> converted = SJJsonToMap.jsonToMap(new JSONObject("{\"value\":null,\"list\":[null,{\"inner\":null}]}"));
                    Object value = converted.get("value");
                    // StandardMessageCodec accepts JSONObject.NULL through value.equals(null).
                    result.success(values("methodChannelSafeNull", value == null || value.equals(null),
                            "actualClass", value == null ? "null" : value.getClass().getName(), "converted", converted));
                } catch (org.json.JSONException error) {
                    result.error("deep_json_input", error.toString(), null);
                }
                return true;
            }
            case "probe.notify":
                SJNotificationUtils.sendNotificationToFlutter(call.argument("name"), call.argument("info"));
                result.success(true);
                return true;
            case "probe.notifyAfter": {
                String name = call.argument("name");
                Map<String, Object> info = call.argument("info");
                Number delay = call.argument("delayMillis");
                main.postDelayed(() -> SJNotificationUtils.sendNotificationToFlutter(name, info), delay == null ? 0 : delay.longValue());
                result.success(true);
                return true;
            }
            case "probe.childEvent": {
                record("child", call.arguments());
                result.success(true);
                return true;
            }
            case "probe.childAction": {
                Map<String, Object> fields = new LinkedHashMap<>(call.<Map<String, Object>>arguments());
                String token = UUID.randomUUID().toString();
                fields.put("token", token);
                childResults.put(token, result);
                main.postDelayed(() -> {
                    MethodChannel.Result expired = childResults.remove(token);
                    if (expired != null) {
                        expired.error("child_timeout", "Child did not acknowledge the action", null);
                    }
                }, 12000);
                SJNotificationUtils.sendNotificationToFlutter("__sj_deep_child_action", fields);
                return true;
            }
            case "probe.childResult": {
                MethodChannel.Result pending = childResults.remove(String.valueOf(call.<Object>argument("token")));
                if (pending != null) {
                    Object error = call.argument("error");
                    if (error != null) {
                        pending.error("child_action_failed", String.valueOf(error), null);
                    } else {
                        pending.success(call.argument("value"));
                    }
                }
                result.success(true);
                return true;
            }
            default:
                return false;
        }
    }

    void close() {
        if (configured) {
            SJNetworkBridge.delegate = originalNetwork;
            SJLogBridge.delegate = originalLog;
            SJCrashBridge.delegate = originalCrash;
            SJNotificationBridge.delegate = originalNotification;
        }
        for (HttpWork request : requests.values()) {
            request.cancel();
        }
        io.shutdownNow();
        childResults.clear();
        main.removeCallbacksAndMessages(null);
    }

    private final class HttpWork implements Runnable {
        final SJNetworkRequest request;
        final SJNetworkBridge.SJNetworkResponseCallback callback;
        final boolean duplicate;
        final AtomicBoolean settled = new AtomicBoolean();
        final long started = SystemClock.elapsedRealtime();
        private HttpURLConnection connection;
        volatile Future<?> future;
        HttpWork(SJNetworkRequest request, SJNetworkBridge.SJNetworkResponseCallback callback, boolean duplicate) {
            this.request = request;
            this.callback = callback;
            this.duplicate = duplicate;
        }
        void cancel() {
            // 先确定取消结果，避免断开连接唤醒工作线程后抢先回复 SocketException。
            finish(SJNetworkResponse.error("deep-test-cancelled"), -999);
            close();
            Future<?> task = future;
            if (task != null) {
                task.cancel(true);
            }
        }
        private synchronized void setConnection(HttpURLConnection current) {
            connection = current;
            connections.incrementAndGet();
            connectionStarted.incrementAndGet();
        }

        void close() {
            HttpURLConnection current;
            synchronized (this) {
                current = connection;
                connection = null;
            }
            if (current != null) {
                current.disconnect();
                connections.decrementAndGet();
                connectionClosed.incrementAndGet();
                record("connectionClosed", values("requestId", request.requestId,
                        "elapsedMs", SystemClock.elapsedRealtime() - started));
            }
        }
        void finish(SJNetworkResponse response, int httpStatus) {
            if (!settled.compareAndSet(false, true)) return;
            requests.remove(request.requestId, this);
            record("response", values("requestId", request.requestId, "httpStatus", httpStatus, "error", response.error,
                    "elapsedMs", SystemClock.elapsedRealtime() - started));
            main.post(() -> {
                try {
                    callback.result(response);
                } catch (RuntimeException error) {
                    record("callbackAfterDetach", values("requestId", request.requestId, "error", error.toString()));
                }
                if (duplicate) {
                    record("duplicateCallback", values("requestId", request.requestId));
                    try {
                        callback.result(response);
                    } catch (RuntimeException expected) {
                        record("duplicateReplyRejectedBySdk",
                                values("requestId", request.requestId, "error", expected.toString()));
                    }
                }
            });
        }
        @Override public void run() {
            try {
                if (settled.get()) return;
                URL url = new URL(request.url);
                if (!"http".equals(url.getProtocol()) || !"127.0.0.1".equals(url.getHost())) {
                    throw new IllegalArgumentException("The deep-test HTTP delegate requires loopback IPv4");
                }
                HttpURLConnection current = (HttpURLConnection) url.openConnection();
                setConnection(current);
                if (settled.get()) {
                    return;
                }
                current.setInstanceFollowRedirects(false);
                current.setConnectTimeout(8000);
                current.setReadTimeout(8000);
                current.setRequestMethod(request.method);
                if (request.headers != null) {
                    for (Object raw : request.headers.entrySet()) {
                        Map.Entry<?, ?> entry = (Map.Entry<?, ?>) raw;
                        current.setRequestProperty(String.valueOf(entry.getKey()), String.valueOf(entry.getValue()));
                    }
                }
                if (!"GET".equals(request.method)) {
                    current.setDoOutput(true);
                    current.setRequestProperty("Content-Type", "application/json; charset=utf-8");
                    byte[] bytes = new JSONObject(request.body).toString().getBytes(StandardCharsets.UTF_8);
                    current.setFixedLengthStreamingMode(bytes.length);
                    try (java.io.OutputStream out = current.getOutputStream()) {
                        out.write(bytes);
                    }
                }
                int status = current.getResponseCode();
                InputStream source = status >= 400 ? current.getErrorStream() : current.getInputStream();
                String json;
                try (InputStream in = source; ByteArrayOutputStream bytes = new ByteArrayOutputStream()) {
                    if (in != null) {
                        byte[] chunk = new byte[4096];
                        int size;
                        while ((size = in.read(chunk)) != -1) {
                            bytes.write(chunk, 0, size);
                        }
                    }
                    json = new String(bytes.toByteArray(), StandardCharsets.UTF_8);
                }
                SJNetworkResponse response = status >= 200 && status < 300
                        ? SJNetworkResponse.data(json) : SJNetworkResponse.error("HTTP status " + status);
                close();
                finish(response, status);
            } catch (Exception error) {
                close();
                finish(SJNetworkResponse.error("HTTP failure: " + error), 0);
            } finally {
                close();
            }
        }
    }
}
