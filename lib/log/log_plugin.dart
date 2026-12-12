import 'dart:async';
import 'package:flutter/services.dart';

/// Native Log
class SJLogPlugin {
  /// Channel
  static const MethodChannel _methodChannel = MethodChannel('com.sijia.flutter/LogMethodChannel');

  /// Log
  /// * [level]   必须，Debug（开发包）, Info（本地）, Error（上传）
  /// * [msg]     必须，内容
  /// * [extra]   可选，扩展信息
  /// * [tag]     必须，模块名称（业务模块：播放器、首页、巡检等）
  /// * [tag1]    可选，标签（播放器：巡检列表、设备详情、多屏等）
  /// * [tag2]    可选，标签（巡检列表：连接、解码、渲染等）
  /// * [tag3]    可选，标签（连接：建立连接、断开连接等）
  static Future<void> log(
    SJLogLevel level,
    String msg,
    String? extra, {
    required String tag,
    String? tag1,
    String? tag2,
    String? tag3,
  }) async {
    await _methodChannel.invokeMethod(
      'nativeLog',
      <String, dynamic>{
        'level': level.value,
        'msg': msg,
        'extra': extra ?? '',
        'tag': tag,
        'tag1': tag1 ?? '',
        'tag2': tag2 ?? '',
        'tag3': tag3 ?? '',
      },
    );
  }

  /// 埋点
  /// * [event]   必须，事件名称
  /// * [extra]   可选，埋点信息
  /// * [config]  可选，埋点控制，信息不会上报
  static Future<void> ut(String event, Map? extra, {Map? config}) async {
    await _methodChannel.invokeMethod(
      'nativeUserTrack',
      <String, dynamic>{
        'event': event,
        'extra': extra ?? {},
        'config': config ?? {},
      },
    );
  }
}

/// Log Level
enum SJLogLevel {
  debug(0), // 开发包
  info(1), // 本地
  error(2); // 上传

  const SJLogLevel(this.value);

  final int value;
}
