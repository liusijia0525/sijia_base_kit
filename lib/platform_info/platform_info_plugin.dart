import 'dart:async';
import 'package:flutter/services.dart';
import 'package:sijia_base_kit/log/log.dart';
import 'package:sijia_base_kit/platform_info/platform_info.dart';

/// Native平台信息
class SJPlatformInfoPlugin {
  /// Log
  static const String _tag = 'FlutterPlatformPlugin';

  static bool _isLoggingEnabled = false;

  static enableLogging(bool enabled) {
    _isLoggingEnabled = enabled;
  }

  /// Channel
  static const MethodChannel _methodChannel = MethodChannel('com.sijia.flutter/PlatformInfoMethodChannel');
  static EventChannel? _eventChannel;

  /// Receive Broadcast from Native
  static void listenNativeEvent() {
    if (_eventChannel == null) {
      _eventChannel = const EventChannel('com.sijia.flutter/PlatformInfoEventChannel');
      _eventChannel?.receiveBroadcastStream().listen(
        (dynamic data) {
          // Event
          if (data is Map) {
            final Map map = data;
            if (map['name'] != null && map['name'] is String) {
              final String name = map['name'] ?? '';
              final Map info = map['info'] ?? {};
              if (_isLoggingEnabled) {
                SJLog.d('Receive native event, name: $name', info, tag: _tag);
              }

              // Dispatch
              switch (name) {
                case 'onEnterBackground':
                  SJPlatformInfo.shared.inBackgroundNotifier.value = true;
                  break;
                case 'onEnterForeground':
                  SJPlatformInfo.shared.inBackgroundNotifier.value = false;
                  break;
              }
            } else {
              SJLog.e('name is null', null, tag: _tag);
            }
          } else {
            SJLog.e('data is not Map', null, tag: _tag);
          }
        },
        onError: (dynamic error) {
          SJLog.e(error, null, tag: _tag);
        },
        cancelOnError: true,
      );
    }
  }

  /// 获取平台信息
  static Future<Map> getPlatformInfo() async {
    final Map<String, dynamic> arguments = <String, dynamic>{};
    final Map? result = await _methodChannel.invokeMethod<Map>('getPlatformInfo', arguments);
    return result ?? {};
  }

  /// 获取设备信息
  static Future<Map> getDeviceInfo() async {
    final Map<String, dynamic> arguments = <String, dynamic>{};
    final Map? result = await _methodChannel.invokeMethod<Map>('getDeviceInfo', arguments);
    return result ?? {};
  }

  /// 获取用户信息
  static Future<Map> getUserInfo() async {
    final Map<String, dynamic> arguments = <String, dynamic>{};
    final Map? result = await _methodChannel.invokeMethod<Map>('getUserInfo', arguments);
    return result ?? {};
  }

  /// 更新用户信息
  static Future<bool> updateUserInfo(Map<String, dynamic> userInfo) async {
    final bool? result = await _methodChannel.invokeMethod<bool>('updateUserInfo', userInfo);
    return result ?? false;
  }
}
