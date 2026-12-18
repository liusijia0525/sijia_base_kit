import 'dart:async';
import 'package:flutter/services.dart';

/// Native Cache
class SJCachePlugin {
  /// Channel
  static const MethodChannel _methodChannel = MethodChannel('com.sijia.flutter/CacheMethodChannel');

  /// 读取
  static Future<dynamic> read(String key) async {
    dynamic data = await _methodChannel.invokeMethod(
      'memory_read',
      <String, dynamic>{
        'key': key,
      },
    );
    return data;
  }

  /// 保存
  static Future<void> save(String key, dynamic data) async {
    await _methodChannel.invokeMethod(
      'memory_save',
      <String, dynamic>{
        'key': key,
        'data': data,
      },
    );
  }

  /// 删除
  static Future<void> remove(String key) async {
    await _methodChannel.invokeMethod(
      'memory_remove',
      <String, dynamic>{
        'key': key,
      },
    );
  }
}
