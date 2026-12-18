package com.sijia.flutter.sijia_base_kit.plugin.notification;

import com.sijia.flutter.sijia_base_kit.plugin.notification.bridge.SJNotificationBridge;

import java.util.ArrayList;
import java.util.Iterator;
import java.util.LinkedList;
import java.util.List;
import java.util.Map;

/**
 * SJNotificationUtils
 */
public class SJNotificationUtils {
    private static final List<SJNotificationPlugin> list = new LinkedList<>();

    public static synchronized void addPlugin(SJNotificationPlugin plugin) {
        // 按对象身份注册，重复绑定不会保留同一个插件多次。
        for (SJNotificationPlugin current : list) {
            if (current == plugin) {
                return;
            }
        }
        list.add(plugin);
    }

    public static synchronized void removePlugin(SJNotificationPlugin plugin) {
        Iterator<SJNotificationPlugin> iterator = list.iterator();
        while (iterator.hasNext()) {
            if (iterator.next() == plugin) {
                iterator.remove();
            }
        }
    }

    /**
     * 向 Flutter 发生通知
     *
     * @param name 通知名词
     * @param info 通知内容
     */
    public static void sendNotificationToFlutter(String name, Map<?, ?> info) {
        // Check
        if (name == null || name.isEmpty()) {
            return;
        }

        final List<SJNotificationPlugin> plugins;
        synchronized (SJNotificationUtils.class) {
            plugins = new ArrayList<>(list);
        }
        // 在锁外分发快照，回调可以注册或解绑引擎，不修改正在迭代的列表。
        for (SJNotificationPlugin plugin : plugins) {
            plugin.sendNotificationToFlutter(name, info);
        }

        // Send notification to Native
        if (SJNotificationBridge.delegate != null) {
            SJNotificationBridge.delegate.receiveEventFromFlutter(name, info);
        }
    }
}
