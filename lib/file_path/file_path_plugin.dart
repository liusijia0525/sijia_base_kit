import 'dart:io';
import 'dart:async';
import 'package:flutter/services.dart';

/// 文件路径
class SJFilePathPlugin {
  /// Channel
  static const MethodChannel _methodChannel = MethodChannel('com.sijia.flutter/FilePathMethodChannel');

  /// 查找 Flutter 资源在本地的路径。找不到时返回空字符串。
  static Future<String> lookupPathForAsset(String flutterAssetPath, {String package = ''}) async {
    final String? path = await _methodChannel.invokeMethod<String>(
      'lookupPathForAsset',
      <String, dynamic>{
        'flutterAssetPath': flutterAssetPath,
        'package': package,
      },
    );
    return path ?? '';
  }

  /// Path to the temporary directory on the device that is not backed up and is
  /// suitable for storing caches of downloaded files.
  ///
  /// Files in this directory may be cleared at any time. This does *not* return
  /// a new temporary directory. Instead, the caller is responsible for creating
  /// (and cleaning up) files or directories within this directory. This
  /// directory is scoped to the calling application.
  ///
  /// Example implementations:
  /// - `NSCachesDirectory` on iOS and macOS.
  /// - `Context.getCacheDir` on Android.
  static Future<Directory?> getTemporaryDirectory() async {
    final String? path = await _methodChannel.invokeMethod<String>(
      'getTemporaryDirectory',
      <String, dynamic>{},
    );
    if (path == null) {
      return null;
    }
    return Directory(path);
  }

  /// Path to a directory where the application may place data that is
  /// user-generated, or that cannot otherwise be recreated by your application.
  ///
  /// Consider using another path, such as [getApplicationSupportDirectory] or
  /// [getExternalStorageDirectory], if the data is not user-generated.
  ///
  /// Example implementations:
  /// - `NSDocumentDirectory` on iOS and macOS.
  /// - The Flutter engine's `PathUtils.getDataDirectory` API on Android.
  static Future<Directory?> getDocumentDirectory() async {
    final String? path = await _methodChannel.invokeMethod<String>(
      'getDocumentDirectory',
      <String, dynamic>{},
    );
    if (path == null) {
      return null;
    }
    return Directory(path);
  }

  /// Path to a directory where the application may place application support
  /// files.
  ///
  /// If this directory does not exist, it is created automatically.
  ///
  /// Use this for files you don’t want exposed to the user. Your app should not
  /// use this directory for user data files.
  ///
  /// Example implementations:
  /// - `NSApplicationSupportDirectory` on iOS and macOS.
  /// - The Flutter engine's `PathUtils.getFilesDir` API on Android.
  static Future<Directory?> getApplicationSupportDirectory() async {
    final String? path = await _methodChannel.invokeMethod<String>(
      'getApplicationSupportDirectory',
      <String, dynamic>{},
    );
    if (path == null) {
      return null;
    }
    return Directory(path);
  }

  /// Path to a directory where the application may access top level storage.
  ///
  /// Example implementation:
  /// - `getExternalFilesDir(null)` on Android.
  static Future<Directory?> getExternalStorageDirectory() async {
    final String? path = await _methodChannel.invokeMethod<String>(
      'getExternalStorageDirectory',
      <String, dynamic>{},
    );
    if (path == null) {
      return null;
    }
    return Directory(path);
  }

  /// Paths to directories where application specific data can be stored
  /// externally.
  ///
  /// These paths typically reside on external storage like separate partitions
  /// or SD cards. Phones may have multiple storage directories available.
  ///
  /// Example implementation:
  /// - Context.getExternalFilesDirs(type) on Android (or
  ///   Context.getExternalFilesDir(type) on API levels below 19).
  static Future<List<Directory>?> getExternalStorageDirectories() async {
    final dynamic paths = await _methodChannel.invokeMethod(
      'getExternalStorageDirectories',
      <String, dynamic>{},
    );
    if (paths == null) {
      return null;
    }
    List<Directory> list = [];
    if (paths is List) {
      for (var path in paths) {
        if (path is String) {
          list.add(Directory(path));
        }
      }
    }
    return list;
  }

  /// Paths to directories where application specific cache data can be stored
  /// externally.
  ///
  /// These paths typically reside on external storage like separate partitions
  /// or SD cards. Phones may have multiple storage directories available.
  ///
  /// Example implementation:
  /// - Context.getExternalCacheDirs() on Android (or
  ///   Context.getExternalCacheDir() on API levels below 19).
  ///
  /// Throws an [UnsupportedError] if this is not supported on the current
  /// platform. This is unlikely to ever be supported on any platform other than
  /// Android.
  static Future<List<Directory>?> getExternalCacheDirectories() async {
    final dynamic paths = await _methodChannel.invokeMethod(
      'getExternalCacheDirectories',
      <String, dynamic>{},
    );
    if (paths == null) {
      return null;
    }
    List<Directory> list = [];
    if (paths is List) {
      for (var path in paths) {
        if (path is String) {
          list.add(Directory(path));
        }
      }
    }
    return list;
  }
}
