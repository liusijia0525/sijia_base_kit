import 'dart:async';
import 'package:sijia_base_kit/cache/cache_plugin.dart';

/// 缓存管理
class SJCacheManager {
  /// 读取
  static Future<dynamic> read(String key) async {
    return await SJCachePlugin.read(key);
  }

  /// 保存
  static Future<void> save(String key, dynamic data) async {
    await SJCachePlugin.save(key, data);
  }

  /// 删除
  static Future<void> remove(String key) async {
    await SJCachePlugin.remove(key);
  }
}
