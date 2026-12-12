package com.sijia.flutter.sijia_base_kit.utils;

import android.util.Log;

import java.util.Collections;
import java.util.List;
import java.util.Map;

import io.flutter.plugin.common.MethodCall;

/**
 * 参数解析
 */
public class SJMethodParser {
    private static final String TAG = "SJMethodParser";

    /**
     * 按实际类型读取参数。
     */
    public static <T> T getArgument(MethodCall call, String key, Class<T> type) {
        if (call == null || key == null) {
            return null;
        }
        try {
            Object argument = call.argument(key);
            return type.isInstance(argument) ? type.cast(argument) : null;
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
            return null;
        }
    }

    /**
     * String
     */
    public static String getString(MethodCall call, String key, String value) {
        try {
            if (call == null || key == null) {
                return value;
            }
            if (call.arguments instanceof Map<?, ?>) {
                return SJMapParser.getString((Map<?, ?>) call.arguments, key, value);
            } else {
                return call.argument(key);
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return value;
    }

    /**
     * boolean
     */
    public static boolean getBoolean(MethodCall call, String key, boolean value) {
        try {
            if (call == null || key == null) {
                return value;
            }
            if (call.arguments instanceof Map<?, ?>) {
                return SJMapParser.getBoolean((Map<?, ?>) call.arguments, key, value);
            } else {
                return Boolean.TRUE.equals(call.argument(key));
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return value;
    }

    /**
     * int
     */
    public static int getInt(MethodCall call, String key, int value) {
        try {
            if (call == null || key == null) {
                return value;
            }
            if (call.arguments instanceof Map<?, ?>) {
                return SJMapParser.getInt((Map<?, ?>) call.arguments, key, value);
            } else {
                Object obj = call.argument(key);
                if (obj instanceof Integer) {
                    return (int) obj;
                }
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return value;
    }

    /**
     * long
     */
    public static long getLong(MethodCall call, String key, long value) {
        try {
            if (call == null || key == null) {
                return value;
            }
            if (call.arguments instanceof Map<?, ?>) {
                return SJMapParser.getLong((Map<?, ?>) call.arguments, key, value);
            } else {
                Object obj = call.argument(key);
                if (obj instanceof Long) {
                    return (long) obj;
                }
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return value;
    }

    /**
     * float
     */
    public static float getFloat(MethodCall call, String key, float value) {
        try {
            if (call == null || key == null) {
                return value;
            }
            if (call.arguments instanceof Map<?, ?>) {
                return SJMapParser.getFloat((Map<?, ?>) call.arguments, key, value);
            } else {
                Object obj = call.argument(key);
                if (obj instanceof Float) {
                    return (float) obj;
                }
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return value;
    }

    /**
     * double
     */
    public static double getDouble(MethodCall call, String key, double value) {
        try {
            if (call == null || key == null) {
                return value;
            }
            if (call.arguments instanceof Map<?, ?>) {
                return SJMapParser.getDouble((Map<?, ?>) call.arguments, key, value);
            } else {
                Object obj = call.argument(key);
                if (obj instanceof Double) {
                    return (double) obj;
                }
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return value;
    }

    /**
     * Map
     */
    public static Map<?, ?> getMap(MethodCall call, String key) {
        try {
            if (call == null || key == null) {
                return Collections.emptyMap();
            }
            if (call.arguments instanceof Map<?, ?>) {
                return SJMapParser.getMap((Map<?, ?>) call.arguments, key, Collections.emptyMap());
            }
            Object argument = call.argument(key);
            if (argument instanceof Map<?, ?>) {
                return (Map<?, ?>) argument;
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return Collections.emptyMap();
    }

    /**
     * List
     */
    public static List<?> getList(MethodCall call, String key) {
        try {
            if (call == null || key == null) {
                return null;
            }
            if (call.arguments instanceof Map<?, ?>) {
                return SJMapParser.getList((Map<?, ?>) call.arguments, key, null);
            }
            Object argument = call.argument(key);
            if (argument instanceof List<?>) {
                return (List<?>) argument;
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return null;
    }
}
