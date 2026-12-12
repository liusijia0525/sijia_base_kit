package com.sijia.flutter.sijia_base_kit.utils;

import android.util.Log;

import java.util.List;
import java.util.Map;

public class SJMapParser {
    private static final String TAG = "SJMapParser";

    /**
     * String
     */
    public static String getString(Map<?, ?> map, String key, String value) {
        try {
            if (map == null || key == null) {
                return value;
            }

            Object obj = map.get(key);
            if (obj != null) {
                if (obj instanceof String) {
                    return (String) obj;
                }
                return obj.toString();
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return value;
    }

    /**
     * boolean
     */
    public static boolean getBoolean(Map<?, ?> map, String key, boolean value) {
        try {
            if (map == null || key == null) {
                return value;
            }

            if (map.containsKey(key)) {
                Object obj = map.get(key);
                if (obj instanceof Boolean) {
                    return (boolean) obj;
                } else if (obj instanceof String) {
                    if ("true".equals(obj)) {
                        return true;
                    } else if ("false".equals(obj)) {
                        return false;
                    }
                }
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return value;
    }

    /**
     * int
     */
    public static int getInt(Map<?, ?> map, String key, int value) {
        try {
            if (map == null || key == null) {
                return value;
            }

            if (map.containsKey(key)) {
                Object obj = map.get(key);
                if (obj instanceof Integer) {
                    return (int) obj;
                } else if (obj instanceof Number) {
                    return ((Number) obj).intValue();
                } else if (obj instanceof String) {
                    return Integer.parseInt((String) obj);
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
    public static long getLong(Map<?, ?> map, String key, long value) {
        try {
            if (map == null || key == null) {
                return value;
            }

            if (map.containsKey(key)) {
                Object obj = map.get(key);
                if (obj instanceof Long) {
                    return (long) obj;
                } else if (obj instanceof Number) {
                    return ((Number) obj).longValue();
                } else if (obj instanceof String) {
                    return Long.parseLong((String) obj);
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
    public static float getFloat(Map<?, ?> map, String key, float value) {
        try {
            if (map == null || key == null) {
                return value;
            }

            if (map.containsKey(key)) {
                Object obj = map.get(key);
                if (obj instanceof Number) {
                    return ((Number) obj).floatValue();
                } else if (obj instanceof String) {
                    return Float.parseFloat((String) obj);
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
    public static double getDouble(Map<?, ?> map, String key, double value) {
        try {
            if (map == null || key == null) {
                return value;
            }

            if (map.containsKey(key)) {
                Object obj = map.get(key);
                if (obj instanceof Number) {
                    return ((Number) obj).doubleValue();
                } else if (obj instanceof String) {
                    return Double.parseDouble((String) obj);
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
    public static Map<?, ?> getMap(Map<?, ?> map, String key, Map<?, ?> value) {
        try {
            if (map == null || key == null) {
                return value;
            }

            if (map.containsKey(key)) {
                Object obj = map.get(key);
                if (obj instanceof Map<?, ?>) {
                    return (Map<?, ?>) obj;
                }
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return value;
    }

    /**
     * List
     */
    public static List<?> getList(Map<?, ?> map, String key, List<?> value) {
        try {
            if (map == null || key == null) {
                return value;
            }

            if (map.containsKey(key)) {
                Object obj = map.get(key);
                if (obj instanceof List<?>) {
                    return (List<?>) obj;
                }
            }
        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return value;
    }

    /**
     * Map to Object
     */
    public static Object toObject(Map<?, ?> map, Class<?> clazz) {
        if (map == null) {
            return null;
        }

        Object obj = null;
        try {
            obj = clazz.getDeclaredConstructor().newInstance();
            //这个方法会遍历map<key, value>中的key，如果bean中有这个属性，就把这个key对应的value值赋给bean的属性。
//            BeanUtils.populate(obj, map);

//            ObjectMapper objectMapper = new ObjectMapper();


//            MapStruct
//            https://github.com/mapstruct/mapstruct

        } catch (Exception e) {
            Log.e(TAG, e.getMessage(), e);
        }
        return obj;
    }
}
