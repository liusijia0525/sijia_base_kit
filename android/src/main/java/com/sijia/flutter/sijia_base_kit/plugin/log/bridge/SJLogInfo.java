package com.sijia.flutter.sijia_base_kit.plugin.log.bridge;

import androidx.annotation.NonNull;

import com.sijia.flutter.sijia_base_kit.utils.*;

import io.flutter.plugin.common.MethodCall;

/**
 * Log DO
 */
public class SJLogInfo {
    private final int level;    // 必须, 日志级别
    public String tag;          // 必须，模块名称
    public String tag1;         // 可选，标签1
    public String tag2;         // 可选，标签2
    public String tag3;         // 可选，标签3
    public String msg;          // 必须，内容
    public String extra;        // 可选，扩展信息

    public SJLogInfo(int level) {
        this.level = level;
    }

    public SJLogInfo(MethodCall call) {
        level = SJMethodParser.getInt(call, "level", 0);
        tag = SJMethodParser.getString(call, "tag", "");
        tag1 = SJMethodParser.getString(call, "tag1", "");
        tag2 = SJMethodParser.getString(call, "tag2", "");
        tag3 = SJMethodParser.getString(call, "tag3", "");
        msg = SJMethodParser.getString(call, "msg", "");
        extra = SJMethodParser.getString(call, "extra", "");
    }

    /**
     * Log Level
     *
     * @return enum
     */
    public SJLogLevel getLogLevel() {
        if (level == 1) {
            return SJLogLevel.Info;
        } else if (level == 2) {
            return SJLogLevel.Error;
        }
        return SJLogLevel.Debug;
    }

    /**
     * 格式化打印
     *
     * @return str
     */
    @NonNull
    public String toString() {
        StringBuilder str = new StringBuilder();

        // level
        if (level == 0) {
            str.append("[Debug]");
        } else if (level == 1) {
            str.append("[Info]");
        } else if (level == 2) {
            str.append("[Error]");
        }

        // tag & tag1 & tag2 & tag3
        str.append("[").append(tag).append("]");
        if (tag1 != null && !tag1.isEmpty()) {
            str.append("[").append(tag1).append("]");
            if (tag2 != null && !tag2.isEmpty()) {
                str.append("[").append(tag2).append("]");
                if (tag3 != null && !tag3.isEmpty()) {
                    str.append("[").append(tag3).append("]");
                }
            }
        }

        // msg
        str.append(" ").append(msg);

        // extra
        if (extra != null) {
            str.append(" extra=").append(extra);
        }

        return str.toString();
    }

    /**
     * Log Level
     */
    public enum SJLogLevel {
        Debug(0), Info(1), Error(2);

        public final int value;

        SJLogLevel(int value) {
            this.value = value;
        }
    }
}
