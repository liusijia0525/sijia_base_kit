import 'dart:async';
import 'package:sijia_base_kit/notification/notification_plugin.dart';
export 'package:sijia_base_kit/notification/notification_plugin.dart';

/// 广播通知
class SJNotification {
  /// Send notification to Native
  /// * [key]   必须
  /// * [info]  可选
  static Future<void> sendNotification(String name, Map? info) async {
    await SJNotificationPlugin.sendNotification(name, info);
  }

  /// 注册监听
  static SJNotificationListener addListener(OnReceiveBroadcast listener) {
    return SJNotificationPlugin.addListener(listener);
  }

  /// 注销监听
  static void removeListener(OnReceiveBroadcast? listener) {
    SJNotificationPlugin.removeListener(listener);
  }

  /// 注销所有监听
  static void removeAllListener() {
    SJNotificationPlugin.removeAllListener();
  }
}
