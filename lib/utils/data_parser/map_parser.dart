import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'map_path_value.dart';
import 'map_deep_copy.dart';

/// Map数据解析
extension SJMapParser on Map {
  /// 解析Map中，String类型

  static String parseString(dynamic map, String key, String value) {
    return readString(map, key) ?? value;
  }

  static String? readString(dynamic map, String key) {
    if (map is Map) {
      return map.getString(key);
    }
    return null;
  }

  String? getString(String? key) {
    try {
      if (key != null) {
        dynamic value = this[key];
        if (value != null) {
          if (value is String) {
            return value;
          } else {
            return value.toString();
          }
        }
      }
    } catch (e, s) {
      if (kDebugMode) {
        print('MapParser:: getString() key: $key\n');
        print('MapParser:: getString() Exception details:\n $e');
        print('MapParser:: getString() Stack trace:\n $s');
      }
    }
    return null;
  }

  /// 获取Map中，bool类型的值

  static bool parseBool(dynamic map, String key, bool value) {
    return readBool(map, key) ?? value;
  }

  static bool? readBool(dynamic map, String key) {
    if (map is Map) {
      return map.getBool(key);
    }
    return null;
  }

  bool? getBool(String? key) {
    try {
      if (key != null) {
        dynamic value = this[key];
        if (value != null) {
          if (value is bool) {
            return value;
          } else if (value is int) {
            if (value == 1) {
              return true;
            } else if (value == 0) {
              return false;
            }
          } else if (value is String) {
            String str = value.trim().toLowerCase();
            if (str == 'true' || str == 'yes' || str == '1') {
              return true;
            } else if (str == 'false' || str == 'no' || str == '0') {
              return false;
            }
          }
        }
      }
    } catch (e, s) {
      if (kDebugMode) {
        print('MapParser:: getBool() key: $key\n');
        print('MapParser:: getBool() Exception details:\n $e');
        print('MapParser:: getBool() Stack trace:\n $s');
      }
    }
    return null;
  }

  /// 获取Map中，int类型的值

  static int parseInt(dynamic map, String key, int value) {
    return readInt(map, key) ?? value;
  }

  static int? readInt(dynamic map, String key) {
    if (map is Map) {
      return map.getInt(key);
    }
    return null;
  }

  int? getInt(String? key) {
    try {
      if (key != null) {
        dynamic value = this[key];
        if (value != null) {
          if (value is int) {
            return value;
          } else if (value is double) {
            return value.toInt();
          } else if (value is String) {
            return int.parse(value);
          }
        }
      }
    } catch (e, s) {
      if (kDebugMode) {
        print('MapParser:: getInt() key: $key\n');
        print('MapParser:: getInt() Exception details:\n $e');
        print('MapParser:: getInt() Stack trace:\n $s');
      }
    }
    return null;
  }

  /// 获取Map中，double类型的值

  static double parseDouble(dynamic map, String key, double value) {
    return readDouble(map, key) ?? value;
  }

  static double? readDouble(dynamic map, String key) {
    if (map is Map) {
      return map.getDouble(key);
    }
    return null;
  }

  double? getDouble(String? key) {
    try {
      if (key != null) {
        dynamic value = this[key];
        if (value != null) {
          if (value is double) {
            return value;
          } else if (value is int) {
            return value.toDouble();
          } else if (value is String) {
            return double.parse(value);
          }
        }
      }
    } catch (e, s) {
      if (kDebugMode) {
        print('MapParser:: getDouble() key: $key\n');
        print('MapParser:: getDouble() Exception details:\n $e');
        print('MapParser:: getDouble() Stack trace:\n $s');
      }
    }
    return null;
  }

  /// Map

  static Map? parseMap(dynamic map, String key, Map value) {
    return readMap(map, key) ?? value;
  }

  static Map? readMap(dynamic map, String key) {
    if (map is Map) {
      return map.getMap(key);
    }
    return null;
  }

  Map? getMap(String? key) {
    dynamic value = this[key];
    if (value != null) {
      if (value is Map) {
        return value;
      } else if (value is String) {
        try {
          return json.decode(value);
        } catch (e, s) {
          if (kDebugMode) {
            print('MapParser:: getMap() key: $key\n');
            print('MapParser:: getMap() Exception details:\n $e');
            print('MapParser:: getMap() Stack trace:\n $s');
          }
        }
      }
    }
    return null;
  }

  /// List

  static List? parseList(dynamic map, String key, List value) {
    return readList(map, key) ?? value;
  }

  static List? readList(dynamic map, String key) {
    if (map is Map) {
      return map.getList(key);
    }
    return null;
  }

  List? getList(String? key) {
    dynamic value = this[key];
    if (value != null && value is List) {
      return value;
    }
    return null;
  }

  /// 读取路径上的值。
  T? getPathValue<T>(String? path, {bool activateStringParser = false}) {
    return SJMapPathValue(this).getPathValue<T>(path, activateStringParser: activateStringParser);
  }

  /// 按路径赋值。
  void setPathValue(String? path, Object? obj) {
    SJMapPathValue(this).setPathValue(path, obj);
  }

  /// 深复制 Map
  static Map<String, dynamic> copy(Map source) {
    return SJMapDeepCopy.copy(source);
  }
}
