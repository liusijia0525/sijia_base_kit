package com.sijia.flutter.sijia_base_kit.plugin.network.traffic;

import android.net.TrafficStats;
import android.os.Process;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

/**
 * 网络流量监控工具。
 * <ul>
 *     <li>统计值是设备本次启动以来的累计值。</li>
 *     <li>设备重启后，系统计数器会重新开始计数。</li>
 *     <li>包含当前 App UID 下所有进程、第三方 SDK 和 WebView 的流量。</li>
 *     <li>统计所有网络接口，不区分 Wi-Fi 和蜂窝网络。</li>
 * </ul>
 */
public final class SJTrafficMonitor {

    @Nullable
    private static SJTrafficInfo baseline = null;

    public static final class SJTrafficInfo {

        public final long uploadedBytes;

        public final long downloadedBytes;

        public SJTrafficInfo(long txBytes, long rxBytes) {
            uploadedBytes = txBytes;
            downloadedBytes = rxBytes;
        }

        public long getTotalBytes() {
            return uploadedBytes + downloadedBytes;
        }

        @NonNull
        @Override
        public String toString() {
            return "TrafficInfo{" + "uploadedBytes=" + uploadedBytes + ", downloadedBytes=" + downloadedBytes + ", totalBytes=" + getTotalBytes() + "}";
        }
    }

    @Nullable
    public static SJTrafficInfo getTrafficSnapshot() {
        // 当前 App 的 Linux UID。
        int uid = Process.myUid();

        // 获取当前 UID 自设备启动以来累计发送的字节数。
        long txBytes = TrafficStats.getUidTxBytes(uid);

        // 获取当前 UID 自设备启动以来累计接收的字节数。
        long rxBytes = TrafficStats.getUidRxBytes(uid);

        // 部分设备可能不支持按 UID 统计流量。
        if (txBytes == TrafficStats.UNSUPPORTED || rxBytes == TrafficStats.UNSUPPORTED) {
            return null;
        }

        // 记录本次App启动的基线
        if (baseline == null) {
            baseline = new SJTrafficInfo(txBytes, rxBytes);
            return new SJTrafficInfo(0, 0);
        }

        return new SJTrafficInfo(txBytes - baseline.uploadedBytes, rxBytes - baseline.downloadedBytes);
    }
}