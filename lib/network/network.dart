import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sijia_base_kit/network/network_plugin.dart';

export 'package:sijia_base_kit/network/network_plugin.dart';
export 'package:sijia_base_kit/utils/data_parser/map_parser.dart';

/// 接口请求
class SJNetwork {
  /// 网络请求
  static Future<SJNetworkResponse> request(
    String url,
    Map? body, {
    SJRequestMethod method = SJRequestMethod.get,
    Map? headers,
    Map? config,
    String? requestId,
  }) async {
    return await SJNetworkPlugin.request(
      url,
      body,
      method: method,
      headers: headers,
      config: config,
      requestId: requestId,
    );
  }

  /// 取消请求
  static Future<void> cancelRequestId(String requestId) async {
    await SJNetworkPlugin.cancelRequestId(requestId);
  }

  /// 网络是否可用
  static Future<bool> isAvailable() async {
    return await SJNetworkPlugin.isAvailable();
  }

  /// 网络是否可用
  static Future<SJNetworkState> networkState() async {
    return await SJNetworkPlugin.getNetworkState();
  }

  /// 注册网络状态监听
  static VoidCallback addNetworkStateListener(OnNetworkChanged listener) {
    return SJNetworkPlugin.addNetworkStateListener(listener);
  }

  /// 注销网络状态监听
  static void removeNetworkStateListener(OnNetworkChanged? listener) {
    SJNetworkPlugin.removeNetworkStateListener(listener);
  }

  /// 获取流量快照
  static Future<SJTrafficInfo?> getTrafficSnapshot() async {
    return await SJNetworkPlugin.getTrafficSnapshot();
  }
}
