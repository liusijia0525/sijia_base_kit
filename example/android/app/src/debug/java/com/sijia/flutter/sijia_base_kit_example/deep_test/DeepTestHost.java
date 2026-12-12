package com.sijia.flutter.sijia_base_kit_example.deep_test;

import android.os.Debug;
import android.os.Handler;
import android.os.Looper;
import android.os.Process;
import android.util.Log;

import com.sijia.flutter.sijia_base_kit.SJFlutterPluginRegister;
import com.sijia.flutter.sijia_base_kit.plugin.air_transfer.AirTransferPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.cache.SJCachePlugin;
import com.sijia.flutter.sijia_base_kit.plugin.crash.SJCrashPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.file_path.SJFilePathPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.file_storage.SJFileStoragePlugin;
import com.sijia.flutter.sijia_base_kit.plugin.log.SJLogPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.network.SJNetworkPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.notification.SJNotificationPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.platform_info.SJPlatformInfoPlugin;

import org.json.JSONObject;

import java.io.File;
import java.io.FileWriter;
import java.io.IOException;
import java.lang.ref.WeakReference;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import io.flutter.FlutterInjector;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.embedding.engine.FlutterEngineGroup;
import io.flutter.embedding.engine.dart.DartExecutor;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

final class DeepTestHost {
    private static final String PACKAGE = "sijia_base_kit";
    private static final String CHANNEL = "sj_deep_test/host";
    private static final String ROOT_ID = "root";
    private static final List<Class<? extends FlutterPlugin>> PLUGINS = Arrays.asList(
            SJLogPlugin.class, SJCachePlugin.class, SJCrashPlugin.class, SJNetworkPlugin.class,
            SJNotificationPlugin.class, SJFilePathPlugin.class, SJFileStoragePlugin.class,
            SJPlatformInfoPlugin.class, AirTransferPlugin.class);

    private final Handler main = new Handler(Looper.getMainLooper());
    private final DeepTestActivity activity;
    private final PackageProbe probe = new PackageProbe();
    private final String sessionId = UUID.randomUUID().toString();
    private final File directory;
    private final List<EngineRecord> records = new ArrayList<>();
    private final Map<String, FlutterEngine> children = new LinkedHashMap<>();
    private FlutterEngineGroup group;
    private int nextChild;
    private int eventCount;
    private int reportCount;
    private int heapCount;
    private int backgrounds;
    private int foregrounds;
    private int backgroundBefore;
    private int foregroundBefore;
    private MethodChannel.Result backgroundResult;

    DeepTestHost(DeepTestActivity activity, FlutterEngine engine) {
        this.activity = activity;
        directory = new File(activity.getFilesDir(), "deep-tests/" + PACKAGE + "/" + sessionId);
        if (!directory.mkdirs() && !directory.isDirectory()) {
            throw new IllegalStateException("Cannot create diagnostic directory: " + directory);
        }
        attach(engine, ROOT_ID);
        event("session", values("directory", directory.getAbsolutePath(), "pid", Process.myPid()));
    }

    private void attach(FlutterEngine engine, String id) {
        EngineRecord record = new EngineRecord(id, engine);
        records.add(record);
        engine.addEngineLifecycleListener(new FlutterEngine.EngineLifecycleListener() {
            @Override
            public void onPreEngineRestart() {
                event("engine.restart", values("engineId", record.id));
            }

            @Override
            public void onEngineWillDestroy() {
                record.destroyCount++;
                event("engine.destroy", values("engineId", record.id, "count", record.destroyCount));
            }
        });
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler((call, result) -> handle(record, call, result));
        event("engine.create", values("engineId", id, "trackedPluginCount", record.plugins.size()));
    }

    private Map<String, Object> snapshot() {
        List<Map<String, Object>> engines = new ArrayList<>();
        List<Map<String, Object>> plugins = new ArrayList<>();
        List<String> alive = new ArrayList<>();
        List<String> active = new ArrayList<>();
        int destroyed = 0;
        for (EngineRecord record : records) {
            FlutterEngine engine = record.engine.get();
            boolean attached = engine != null && engine.getDartExecutor().isExecutingDart()
                    && record.destroyCount == 0;
            if (engine != null) {
                alive.add(record.id);
            }
            if (attached) {
                active.add(record.id);
            }
            if (record.destroyCount > 0) {
                destroyed++;
            }
            engines.add(values("engineId", record.id, "id", record.id, "alive", engine != null,
                    "attached", attached, "destroyCount", record.destroyCount));
            for (Map.Entry<String, WeakReference<FlutterPlugin>> plugin : record.plugins.entrySet()) {
                plugins.add(values("engineId", record.id, "name", plugin.getKey(),
                        "alive", plugin.getValue().get() != null));
            }
        }
        return values("package", PACKAGE, "sessionId", sessionId, "engineCreated", records.size(),
                "engineDestroyed", destroyed, "engineAliveIds", alive, "engineIds", active,
                "engines", engines, "pluginRefs", plugins, "abilityAlive", !activity.isDestroyed(),
                "activityAlive", !activity.isDestroyed(), "managedChildren", children.size(),
                "backgrounds", backgrounds, "foregrounds", foregrounds, "packageState", probe.snapshot(),
                "pssKb", Debug.getPss(), "nativeAllocatedBytes", Debug.getNativeHeapAllocatedSize());
    }

    private void handle(EngineRecord record, MethodCall call, MethodChannel.Result result) {
        try {
            switch (call.method) {
                case "bootstrap":
                    result.success(values("package", PACKAGE, "sessionId", sessionId, "engineId", record.id,
                            "isChild", !ROOT_ID.equals(record.id), "filesDir", activity.getFilesDir().getAbsolutePath(),
                            "reportDirectory", directory.getAbsolutePath(), "httpBaseUrl", "http://127.0.0.1:18765"));
                    break;
                case "snapshot":
                    result.success(snapshot());
                    break;
                case "recordEvent":
                    writeJson("events.jsonl", call.arguments(), true);
                    result.success(null);
                    break;
                case "finish":
                    File report = writeJson("report-" + (++reportCount) + ".json", call.arguments(), false);
                    event("report", values("path", report.getAbsolutePath()));
                    result.success(values("reportPath", report.getAbsolutePath()));
                    break;
                case "collect":
                    event("gc.request", values());
                    System.gc();
                    System.runFinalization();
                    main.postDelayed(() -> result.success(snapshot()), 750);
                    break;
                case "backgroundRoundTrip":
                    awaitBackgroundRoundTrip(call.argument("holdMillis"), result);
                    break;
                case "createEngine":
                    result.success(values("engineId", createChild()));
                    break;
                case "destroyEngine":
                    destroyChild(call.argument("engineId"), result);
                    break;
                case "detachPlugins":
                    detachPlugins(record.engine.get(), result);
                    break;
                case "heapSnapshot":
                    File heap = new File(directory, "heap-" + (++heapCount) + ".hprof");
                    Debug.dumpHprofData(heap.getAbsolutePath());
                    result.success(values("path", heap.getAbsolutePath(), "sizeBytes", heap.length(),
                            "snapshot", snapshot()));
                    break;
                case "closeRoot":
                    result.success(true);
                    main.post(activity::finish);
                    break;
                default:
                    if (!probe.onMethodCall(call, result)) {
                        result.notImplemented();
                    }
            }
        } catch (Exception error) {
            event("host.error", values("method", call.method, "error", error.toString()));
            result.error("deep_host_error", error.toString(), null);
        }
    }

    private String createChild() {
        if (group == null) {
            group = new FlutterEngineGroup(activity.getApplicationContext());
        }
        String id = "child-" + (++nextChild);
        DartExecutor.DartEntrypoint entry = new DartExecutor.DartEntrypoint(
                FlutterInjector.instance().flutterLoader().findAppBundlePath(), "deepChildMain");
        FlutterEngine child = group.createAndRunEngine(
                new FlutterEngineGroup.Options(activity).setDartEntrypoint(entry).setInitialRoute(id));
        try {
            SJFlutterPluginRegister.registerWith(child);
            attach(child, id);
            children.put(id, child);
            return id;
        } catch (RuntimeException error) {
            child.destroy();
            throw error;
        }
    }

    private void destroyChild(String id, MethodChannel.Result result) {
        FlutterEngine child = children.get(id);
        if (child == null) {
            result.error("deep_unknown_engine", id, null);
            return;
        }
        result.success(true);
        main.post(() -> {
            if (children.remove(id) != null) {
                child.destroy();
            }
        });
    }

    private void detachPlugins(FlutterEngine engine, MethodChannel.Result result) {
        if (engine == null || !children.isEmpty()) {
            result.error("deep_engine_state", "An active engine with no children is required", null);
            return;
        }
        List<String> removed = new ArrayList<>();
        for (Class<? extends FlutterPlugin> type : PLUGINS) {
            if (engine.getPlugins().has(type)) {
                engine.getPlugins().remove(type);
                removed.add(type.getSimpleName());
            }
        }
        event("plugins.detached", values("removed", removed));
        result.success(values("removed", removed, "engineRetainedForDiagnostics", true));
    }

    private void awaitBackgroundRoundTrip(Number holdMillis, MethodChannel.Result result) {
        if (backgroundResult != null) {
            result.error("deep_background_pending", "A background round trip is already pending", null);
            return;
        }
        backgroundResult = result;
        backgroundBefore = backgrounds;
        foregroundBefore = foregrounds;
        event("background.request", values("holdMillis", holdMillis == null ? 1600 : holdMillis));
        main.postDelayed(() -> {
            if (backgroundResult == result) {
                backgroundResult = null;
                result.error("deep_background_timeout", "Background and resume were not observed", null);
            }
        }, 18000);
    }

    void onForeground() {
        foregrounds++;
        event("ability.foreground", values());
        if (backgroundResult != null && backgrounds > backgroundBefore) {
            MethodChannel.Result result = backgroundResult;
            backgroundResult = null;
            int backgroundCount = backgrounds - backgroundBefore;
            int foregroundCount = foregrounds - foregroundBefore;
            main.postDelayed(() -> result.success(values("backgrounds", backgroundCount,
                    "foregrounds", foregroundCount)), 80);
        }
    }

    void onBackground() {
        backgrounds++;
        event("ability.background", values());
    }

    void close() {
        main.removeCallbacksAndMessages(null);
        probe.close();
        for (FlutterEngine child : children.values()) {
            child.destroy();
        }
        children.clear();
        event("ability.destroy", values());
    }

    private void event(String name, Map<String, Object> fields) {
        Map<String, Object> value = values("package", PACKAGE, "sessionId", sessionId,
                "event", name, "sequence", ++eventCount, "time", System.currentTimeMillis());
        value.putAll(fields);
        writeJson("native-events.jsonl", value, true);
        Log.i("SJDeepHost", new JSONObject(value).toString());
    }

    private File writeJson(String name, Map<?, ?> values, boolean append) {
        File path = new File(directory, name);
        try (FileWriter writer = new FileWriter(path, append)) {
            writer.write(new JSONObject(values).toString());
            writer.write('\n');
        } catch (IOException error) {
            throw new IllegalStateException("Cannot write diagnostic file " + path, error);
        }
        return path;
    }

    static Map<String, Object> values(Object... pairs) {
        Map<String, Object> values = new LinkedHashMap<>();
        for (int i = 0; i < pairs.length; i += 2) {
            values.put((String) pairs[i], pairs[i + 1]);
        }
        return values;
    }

    private static final class EngineRecord {
        final String id;
        final WeakReference<FlutterEngine> engine;
        final Map<String, WeakReference<FlutterPlugin>> plugins = new LinkedHashMap<>();
        int destroyCount;

        EngineRecord(String id, FlutterEngine engine) {
            this.id = id;
            this.engine = new WeakReference<>(engine);
            for (Class<? extends FlutterPlugin> type : PLUGINS) {
                FlutterPlugin plugin = engine.getPlugins().get(type);
                if (plugin == null) {
                    throw new IllegalStateException("Missing " + type.getName() + " on " + id);
                }
                plugins.put(type.getSimpleName(), new WeakReference<>(plugin));
            }
        }
    }
}
