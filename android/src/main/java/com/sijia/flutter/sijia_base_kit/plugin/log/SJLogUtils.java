package com.sijia.flutter.sijia_base_kit.plugin.log;

import android.util.Log;

import com.google.gson.Gson;
import com.sijia.flutter.sijia_base_kit.plugin.log.bridge.SJLogBridge;
import com.sijia.flutter.sijia_base_kit.plugin.log.bridge.SJLogInfo;

import java.util.Map;

public class SJLogUtils {
    private static final String TAG = "SJLogUtils";

    private static final Gson gson = new Gson();

    /**
     * Debug
     */
    public static void d(String msg, String extra, String tag, String tag1, String tag2, String tag3) {
        SJLogInfo logInfo = new SJLogInfo(0);
        logInfo.tag = tag;
        logInfo.tag1 = tag1;
        logInfo.tag2 = tag2;
        logInfo.tag3 = tag3;
        logInfo.msg = msg;
        logInfo.extra = extra;
        if (SJLogBridge.delegate != null) {
            SJLogBridge.delegate.log(logInfo);
        } else {
            Log.d(TAG, logInfo.toString());
        }
    }

    public static void d(String msg, Map<?, ?> map, String tag, String tag1, String tag2, String tag3) {
        d(msg, gson.toJson(map), tag, tag1, tag2, tag3);
    }

    /**
     * Info
     */
    public static void i(String msg, String extra, String tag, String tag1, String tag2, String tag3) {
        SJLogInfo logInfo = new SJLogInfo(1);
        logInfo.tag = tag;
        logInfo.tag1 = tag1;
        logInfo.tag2 = tag2;
        logInfo.tag3 = tag3;
        logInfo.msg = msg;
        logInfo.extra = extra;
        if (SJLogBridge.delegate != null) {
            SJLogBridge.delegate.log(logInfo);
        } else {
            Log.d(TAG, logInfo.toString());
        }
    }

    public static void i(String msg, Map<?, ?> map, String tag, String tag1, String tag2, String tag3) {
        i(msg, gson.toJson(map), tag, tag1, tag2, tag3);
    }

    /**
     * Error
     */
    public static void e(String msg, String extra, String tag, String tag1, String tag2, String tag3) {
        SJLogInfo logInfo = new SJLogInfo(2);
        logInfo.tag = tag;
        logInfo.tag1 = tag1;
        logInfo.tag2 = tag2;
        logInfo.tag3 = tag3;
        logInfo.msg = msg;
        logInfo.extra = extra;
        if (SJLogBridge.delegate != null) {
            SJLogBridge.delegate.log(logInfo);
        } else {
            Log.d(TAG, logInfo.toString());
        }
    }

    public static void e(String msg, Map<?, ?> map, String tag, String tag1, String tag2, String tag3) {
        e(msg, gson.toJson(map), tag, tag1, tag2, tag3);
    }

}
