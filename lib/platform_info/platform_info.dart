import 'package:flutter/widgets.dart';
import 'package:sijia_base_kit/platform_info/platform_info_plugin.dart';

/// 平台前后台状态。
class SJPlatformInfo {
  SJPlatformInfo._();

  /// 单例
  static final SJPlatformInfo shared = SJPlatformInfo._();

  /// 后台运行。赋值发生变化时通知监听者。
  final ValueNotifier<bool> inBackgroundNotifier = ValueNotifier<bool>(false);

  bool get inBackground => inBackgroundNotifier.value;

  bool get isForeground => !inBackgroundNotifier.value;

  /// 获取平台信息
  static Future<Map> getPlatformInfo() async {
    return SJPlatformInfoPlugin.getPlatformInfo();
  }

  /// 获取设备信息
  static Future<Map> getDeviceInfo() async {
    return SJPlatformInfoPlugin.getDeviceInfo();
  }

  /// 获取用户信息
  static Future<Map> getUserInfo() async {
    return SJPlatformInfoPlugin.getUserInfo();
  }

  /// 更新用户信息
  static Future<bool> updateUserInfo(Map<String, dynamic> userInfo) async {
    return SJPlatformInfoPlugin.updateUserInfo(userInfo);
  }
}
