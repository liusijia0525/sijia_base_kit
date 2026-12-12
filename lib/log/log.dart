import 'dart:convert';
import 'dart:developer';
import 'package:flutter/foundation.dart';
import 'log_plugin.dart';

/// Native Log
class SJLog {
  /// Flutter Print
  static bool isFlutterPrint = true;

  /// Debug（开发包）
  /// * [msg]     必须，内容
  /// * [extra]   可选，扩展信息
  /// * [tag]     必须，模块名称（业务模块：播放器、首页、巡检等）
  /// * [tag1]    可选，标签（播放器：巡检列表、设备详情、多屏等）
  /// * [tag2]    可选，标签（巡检列表：连接、解码、渲染等）
  /// * [tag3]    可选，标签（连接：建立连接、断开连接等）
  static void d(
    String msg,
    Map? extra, {
    required String tag,
    String? tag1,
    String? tag2,
    String? tag3,
  }) {
    if (kDebugMode) {
      try {
        if (isFlutterPrint) {
          String str = '[SJLog]';
          str += '[$tag]';
          if (tag1 != null) {
            str += '[$tag1]';
          }
          if (tag2 != null) {
            str += '[$tag2]';
          }
          if (tag3 != null) {
            str += '[$tag3]';
          }
          str += ' $msg';
          if (extra != null) {
            str += ' $extra';
          }
          log(str);
        }
        SJLogPlugin.log(SJLogLevel.debug, msg, json.encode(extra), tag: tag, tag1: tag1, tag2: tag2, tag3: tag3);
      } catch (e, s) {
        print('Exception details:\n $e');
        print('Stack trace:\n $s');
      }
    }
  }

  /// Info（本地）
  /// * [msg]     必须，内容
  /// * [extra]   可选，扩展信息
  /// * [tag]     必须，模块名称（业务模块：播放器、首页、巡检等）
  /// * [tag1]    可选，标签（播放器：巡检列表、设备详情、多屏等）
  /// * [tag2]    可选，标签（巡检列表：连接、解码、渲染等）
  /// * [tag3]    可选，标签（连接：建立连接、断开连接等）
  static void i(
    String msg,
    Map? extra, {
    required String tag,
    String? tag1,
    String? tag2,
    String? tag3,
  }) {
    if (isFlutterPrint) {
      String str = '[SJLog]';
      str += '[$tag]';
      if (tag1 != null) {
        str += '[$tag1]';
      }
      if (tag2 != null) {
        str += '[$tag2]';
      }
      if (tag3 != null) {
        str += '[$tag3]';
      }
      str += ' $msg';
      if (extra != null) {
        str += ' $extra';
      }
      log(str);
    }
    SJLogPlugin.log(SJLogLevel.info, msg, json.encode(extra), tag: tag, tag1: tag1, tag2: tag2, tag3: tag3);
  }

  /// Error（上传）
  /// * [msg]     必须，内容
  /// * [extra]   可选，扩展信息
  /// * [tag]     必须，模块名称（业务模块：播放器、首页、巡检等）
  /// * [tag1]    可选，标签（播放器：巡检列表、设备详情、多屏等）
  /// * [tag2]    可选，标签（巡检列表：连接、解码、渲染等）
  /// * [tag3]    可选，标签（连接：建立连接、断开连接等）
  static void e(
    String msg,
    Map? extra, {
    required String tag,
    String? tag1,
    String? tag2,
    String? tag3,
  }) {
    if (isFlutterPrint) {
      String str = '[SJLog]';
      str += '[$tag]';
      if (tag1 != null) {
        str += '[$tag1]';
      }
      if (tag2 != null) {
        str += '[$tag2]';
      }
      if (tag3 != null) {
        str += '[$tag3]';
      }
      str += ' $msg';
      if (extra != null) {
        str += ' $extra';
      }
      log(str);
    }
    SJLogPlugin.log(SJLogLevel.error, msg, json.encode(extra), tag: tag, tag1: tag1, tag2: tag2, tag3: tag3);
  }

  /// 埋点
  /// * [event]   必须，事件名称
  /// * [extra]   可选，埋点信息
  /// * [config]  可选，埋点控制，信息不会上报
  static void ut(String event, Map? extra, {Map? config}) {
    SJLogPlugin.ut(event, extra, config: config);
  }
}
