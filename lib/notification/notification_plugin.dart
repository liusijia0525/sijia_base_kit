import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sijia_base_kit/log/log.dart';

/// 收到广播
typedef OnReceiveBroadcast = void Function(String key, Map info);

/// 广播通知
class SJNotificationPlugin {
  /// Log
  static const String _tag = 'FlutterNotifyPlugin';

  static bool _isLoggingEnabled = false;

  static enableLogging(bool enabled) {
    _isLoggingEnabled = enabled;
  }

  /// Channel
  static const MethodChannel _methodChannel = MethodChannel('com.sijia.flutter/NotificationMethodChannel');
  static EventChannel? _eventChannel;

  /// Listeners
  static final Set<OnReceiveBroadcast> _listeners = <OnReceiveBroadcast>{};

  /// 注册监听
  static SJNotificationListener addListener(OnReceiveBroadcast listener) {
    _listeners.add(listener);
    return SJNotificationListener(() => _listeners.remove(listener));
  }

  /// 注销监听
  static void removeListener(OnReceiveBroadcast? listener) {
    if (listener == null) {
      return;
    }
    _listeners.remove(listener);
  }

  /// 注销所以监听
  static void removeAllListener() {
    _listeners.clear();
  }

  /// Receive Broadcast from Native
  static void listenNativeEvent() {
    if (_eventChannel == null) {
      _eventChannel = const EventChannel('com.sijia.flutter/NotificationEventChannel');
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
              final Set<OnReceiveBroadcast> listeners = Set<OnReceiveBroadcast>.from(_listeners);
              for (final OnReceiveBroadcast listener in listeners) {
                try {
                  listener(name, info);
                } catch (exception, stack) {
                  FlutterError.reportError(
                    FlutterErrorDetails(
                      exception: exception,
                      stack: stack,
                      library: 'SJNotificationPlugin',
                      context: ErrorDescription('While dispatching notifications for $listener'),
                    ),
                  );
                }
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

  /// Send notification to Native
  /// * [key]   必须
  /// * [info]  可选
  static Future<void> sendNotification(String name, Map? info) async {
    await _methodChannel.invokeMethod(
      'sendNotification',
      <String, dynamic>{
        'name': name,
        'info': info ?? {},
      },
    );
  }
}

/// 释放监听
class SJNotificationListener {
  SJNotificationListener(this.onCancelListener);

  final VoidCallback onCancelListener;

  void dispose() {
    onCancelListener.call();
  }

  void cancel() {
    dispose();
  }
}
