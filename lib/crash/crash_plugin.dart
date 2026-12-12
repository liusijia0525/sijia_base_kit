import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Crash（Exception）
class SJCrashPlugin {
  /// Channel
  static const MethodChannel _methodChannel = MethodChannel('com.sijia.flutter/CrashMethodChannel');

  /// 上报
  static Future<void> post(FlutterErrorDetails flutterErrorDetails) async {
    await _methodChannel.invokeMethod(
      'post',
      <String, dynamic>{
        'exception': flutterErrorDetails.exception.toString(),
        'stack': flutterErrorDetails.stack?.toString() ?? '',
      },
    );
  }
}
