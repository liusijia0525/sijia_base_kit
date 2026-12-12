import 'dart:async';
import 'package:flutter/services.dart';

/// Air Transfer
class AirTransferPlugin {
  /// Channel
  static const MethodChannel _methodChannel = MethodChannel('com.sijia.flutter/AirTransferMethodChannel');

  /// 启动一次广播订阅。
  ///
  /// 返回这次订阅的编号，以及端口是否已经绑上。
  /// 原生返回 Map 时使用其中的 ticket 与 started。只返回 bool 的旧实现编号为 0。
  static Future<AirTransferSubscription> startBroadcastReceiver() async {
    final Object? result = await _methodChannel.invokeMethod<Object>(
      'startBroadcastReceiver',
      <String, dynamic>{},
    );
    if (result is Map) {
      final Object? rawTicket = result['ticket'];
      final int ticket = rawTicket is num ? rawTicket.toInt() : 0;
      return AirTransferSubscription(ticket: ticket, started: result['started'] == true);
    }
    return AirTransferSubscription(ticket: 0, started: result == true);
  }

  /// 停止指定编号的订阅。编号不存在时不会释放其他订阅。
  static Future<bool> stopBroadcastReceiver(int ticket) async {
    final bool? result = await _methodChannel.invokeMethod<bool>(
      'stopBroadcastReceiver',
      <String, dynamic>{'ticket': ticket},
    );
    return result == true;
  }
}

/// 一次广播接收订阅。
class AirTransferSubscription {
  /// 创建一次订阅结果。
  const AirTransferSubscription({
    required this.ticket,
    required this.started,
  });

  /// 本次启动的编号。0 表示没有返回有效编号。
  final int ticket;

  /// 端口是否已经绑定成功。
  final bool started;
}
