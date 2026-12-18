import 'package:flutter/services.dart';

/// 文件存储通道
class SJFileStoragePlugin {
  static const MethodChannel _methodChannel = MethodChannel('com.sijia.flutter/FileStorageMethodChannel');

  /// 获取存储目录
  static Future<String?> getStorageDir() async {
    final String? value = await _methodChannel.invokeMethod<String>('getStorageDir');
    if (value == null || value.isEmpty) {
      return null;
    }
    return value;
  }

  /// 获取临时目录
  static Future<String?> getTempDir() async {
    final String? value = await _methodChannel.invokeMethod<String>('getTempDir');
    if (value == null || value.isEmpty) {
      return null;
    }
    return value;
  }

  /// 创建 [path] 指向的目录。目录已存在时返回 true。
  static Future<bool> createDirAtPath(String path) async {
    final bool? created = await _methodChannel.invokeMethod<bool>(
      'createDirAtPath',
      <String, dynamic>{'path': path},
    );
    return created ?? false;
  }
}
