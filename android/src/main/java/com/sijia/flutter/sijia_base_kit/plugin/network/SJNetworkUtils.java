package com.sijia.flutter.sijia_base_kit.plugin.network;

import java.util.ArrayList;
import java.util.Iterator;
import java.util.LinkedList;
import java.util.List;

/**
 * SJNetworkUtils
 */
public class SJNetworkUtils {
    private static final List<SJNetworkPlugin> list = new LinkedList<>();

    public static synchronized void addPlugin(SJNetworkPlugin plugin) {
        // 按对象身份注册，重复绑定不会保留同一个插件多次。
        for (SJNetworkPlugin current : list) {
            if (current == plugin) {
                return;
            }
        }
        list.add(plugin);
    }

    public static synchronized void removePlugin(SJNetworkPlugin plugin) {
        Iterator<SJNetworkPlugin> iterator = list.iterator();
        while (iterator.hasNext()) {
            if (iterator.next() == plugin) {
                iterator.remove();
            }
        }
    }

    /**
     * 网络发生变化
     *
     * @param isAvailable  当前网络是否可用
     * @param networkState 0=网络异常, 1=未知, 2=wifi , 3=蜂窝
     */
    public static void onNetworkChanged(boolean isAvailable, int networkState) {
        final List<SJNetworkPlugin> plugins;
        synchronized (SJNetworkUtils.class) {
            plugins = new ArrayList<>(list);
        }
        // 在锁外分发快照，回调可以注册或解绑引擎，不修改正在迭代的列表。
        for (SJNetworkPlugin plugin : plugins) {
            plugin.onNetworkChanged(isAvailable, networkState);
        }
    }
}
