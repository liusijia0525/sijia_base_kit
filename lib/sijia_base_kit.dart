library sijia_base_kit;

import 'dart:io';

import 'package:sijia_base_kit/network/network_plugin.dart';
import 'package:sijia_base_kit/notification/notification_plugin.dart';
import 'package:sijia_base_kit/platform_info/platform_info_plugin.dart';

export 'package:sijia_base_kit/view_model/view_model.dart';
export 'package:sijia_base_kit/utils/uuid/unique_key.dart';
export 'package:sijia_base_kit/utils/task_runner/run_once.dart';
export 'package:sijia_base_kit/utils/data_parser/string_parser.dart';
export 'package:sijia_base_kit/utils/data_parser/map_parser.dart';
export 'package:sijia_base_kit/utils/data_parser/map_deep_copy.dart';
export 'package:sijia_base_kit/utils/data_parser/map_path_value.dart';
export 'package:sijia_base_kit/utils/data_parser/list_parser.dart';
export 'package:sijia_base_kit/log/log.dart';
export 'package:sijia_base_kit/cache/cache_manager.dart';
export 'package:sijia_base_kit/crash/crash_collector.dart';
export 'package:sijia_base_kit/file_path/file_path_plugin.dart';
export 'package:sijia_base_kit/file_storage/file_storage_plugin.dart';
export 'package:sijia_base_kit/network/network.dart';
export 'package:sijia_base_kit/notification/notification.dart';
export 'package:sijia_base_kit/platform_info/platform_info.dart';

/// 基础工具
class SJBaseKit {
  /// 初始化模块
  static void initialize() {
    // 注册监听
    SJNetworkPlugin.listenNativeEvent();
    SJNotificationPlugin.listenNativeEvent();
    SJPlatformInfoPlugin.listenNativeEvent();
  }
}

/// 平台操作系统
class PlatformOS {
  static bool get isHarmonyOS => Platform.operatingSystem == 'ohos';

  static bool get isWindows => Platform.isWindows;

  static bool get isLinux => Platform.isLinux;

  static bool get isAndroid => Platform.isAndroid;

  static bool get isMacOS => Platform.isMacOS;

  static bool get isIOS => Platform.isIOS;

  static bool get isFuchsia => Platform.isFuchsia;
}
