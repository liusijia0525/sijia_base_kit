import 'dart:io';

import 'package:sijia_base_kit/file_storage/file_storage_plugin.dart';

class SJFileUtils {
  /// 获取存储目录
  static Future<String> getStorageDir() async {
    final String dir = await SJFileStoragePlugin.getStorageDir() ?? '';

    /// 如果目录是文件，则删除
    final FileSystemEntityType type = await FileSystemEntity.type(dir);
    if (type == FileSystemEntityType.file) {
      await File(dir).delete();
    }

    /// 如果目录不存在，则创建
    await createDir('$dir/');
    return dir;
  }

  /// 获取临时目录
  static Future<String> getTempDir() async {
    final String dir = await SJFileStoragePlugin.getTempDir() ?? '';

    /// 如果目录是文件，则删除
    final FileSystemEntityType type = await FileSystemEntity.type(dir);
    if (type == FileSystemEntityType.file) {
      await File(dir).delete();
    }

    /// 如果目录不存在，则创建
    await createDir('$dir/');
    return dir;
  }

  /// 创建目录
  static Future<void> createDir(String dir) async {
    if (dir.endsWith('/')) {
      await createDirAtPath(dir);
    } else {
      await createDirAtPath('$dir/');
    }
  }

  /// 创建目录（根据文件完整路径，创建其父目录，确保文件所在目录存在）
  static Future<void> createDirAtPath(String path) async {
    final Directory targetDir = Directory(path.substring(0, path.lastIndexOf('/')));
    if (Platform.isIOS) {
      await SJFileStoragePlugin.createDirAtPath(targetDir.path);
    } else {
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }
    }
  }
}
