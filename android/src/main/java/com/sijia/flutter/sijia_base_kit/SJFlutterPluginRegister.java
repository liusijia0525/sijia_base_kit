package com.sijia.flutter.sijia_base_kit;

import com.sijia.flutter.sijia_base_kit.plugin.air_transfer.AirTransferPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.cache.SJCachePlugin;
import com.sijia.flutter.sijia_base_kit.plugin.crash.SJCrashPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.log.SJLogPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.network.SJNetworkPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.notification.SJNotificationPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.file_path.SJFilePathPlugin;
import com.sijia.flutter.sijia_base_kit.plugin.file_storage.SJFileStoragePlugin;
import com.sijia.flutter.sijia_base_kit.plugin.platform_info.SJPlatformInfoPlugin;

import java.util.HashSet;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.embedding.engine.plugins.FlutterPlugin;

public class SJFlutterPluginRegister extends HashSet<FlutterPlugin> {
    public SJFlutterPluginRegister() {
        add(new SJLogPlugin());
        add(new SJCachePlugin());
        add(new SJCrashPlugin());
        add(new SJNetworkPlugin());
        add(new SJNotificationPlugin());
        add(new SJFilePathPlugin());
        add(new SJFileStoragePlugin());
        add(new SJPlatformInfoPlugin());
        add(new AirTransferPlugin());
    }

    public static void registerWith(FlutterEngine engine) {
        if (!engine.getPlugins().has(SJLogPlugin.class)) {
            engine.getPlugins().add(new SJLogPlugin());
        }
        if (!engine.getPlugins().has(SJFilePathPlugin.class)) {
            engine.getPlugins().add(new SJFilePathPlugin());
        }
        if (!engine.getPlugins().has(SJFileStoragePlugin.class)) {
            engine.getPlugins().add(new SJFileStoragePlugin());
        }
        if (!engine.getPlugins().has(SJCachePlugin.class)) {
            engine.getPlugins().add(new SJCachePlugin());
        }
        if (!engine.getPlugins().has(SJCrashPlugin.class)) {
            engine.getPlugins().add(new SJCrashPlugin());
        }
        if (!engine.getPlugins().has(SJNetworkPlugin.class)) {
            engine.getPlugins().add(new SJNetworkPlugin());
        }
        if (!engine.getPlugins().has(SJNotificationPlugin.class)) {
            engine.getPlugins().add(new SJNotificationPlugin());
        }
        if (!engine.getPlugins().has(SJPlatformInfoPlugin.class)) {
            engine.getPlugins().add(new SJPlatformInfoPlugin());
        }
        if (!engine.getPlugins().has(AirTransferPlugin.class)) {
            engine.getPlugins().add(new AirTransferPlugin());
        }
    }
}
