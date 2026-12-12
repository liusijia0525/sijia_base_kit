import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sijia_base_kit/log/log.dart';
import 'package:sijia_base_kit/utils/data_parser/map_parser.dart';

/// 网络状态发生变化
typedef OnNetworkChanged = void Function(bool isAvailable, SJNetworkState networkState);

/// Network State
enum SJNetworkState {
  disconnect(0), // 网络异常
  unknown(1), // 未知
  wifi(2), // WiFi
  cellular(3); // 蜂窝(4G, 5G)

  const SJNetworkState(this.value);

  final int value;
}

/// Method
enum SJRequestMethod {
  get('GET'),
  post('POST'),
  put('PUT'),
  delete('DELETE');

  const SJRequestMethod(this.value);

  final String value;
}

/// Native网络通信
class SJNetworkPlugin {
  /// Log
  static const String _tag = 'FlutterNetwork';

  /// Channel
  static const MethodChannel _methodChannel = MethodChannel('com.sijia.flutter/NetworkMethodChannel');

  /// Listeners
  static final Set<OnNetworkChanged> _listeners = <OnNetworkChanged>{};

  /// 当前网络状态
  static SJNetworkState _currentNetworkState = SJNetworkState.unknown;

  /// 注册网络状态监听
  static VoidCallback addNetworkStateListener(OnNetworkChanged listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  /// 注销网络状态监听
  static void removeNetworkStateListener(OnNetworkChanged? listener) {
    if (listener == null) {
      return;
    }
    _listeners.remove(listener);
  }

  /// listen Native Event
  static void listenNativeEvent() {
    _methodChannel.setMethodCallHandler((MethodCall call) async {
      SJLog.d('Call: ${call.method}', call.arguments, tag: _tag);

      switch (call.method) {
        case "onNetworkChanged":
          if (call.arguments is Map) {
            // arguments
            final Map map = call.arguments;
            final bool isAvailable = map.getBool('isAvailable') ?? false;
            final SJNetworkState networkState = _getNetworkState(map.getInt('networkState') ?? 0);

            // Update
            if (_currentNetworkState != networkState) {
              _currentNetworkState = networkState;

              // Dispatch
              final Set<OnNetworkChanged> listeners = Set<OnNetworkChanged>.from(_listeners);
              for (final OnNetworkChanged listener in listeners) {
                try {
                  listener(isAvailable, networkState);
                } catch (exception, stack) {
                  FlutterError.reportError(
                    FlutterErrorDetails(
                      exception: exception,
                      stack: stack,
                      library: 'NetworkPlugin',
                      context: ErrorDescription('while dispatching notifications for $listener'),
                    ),
                  );
                }
              }
            }
          } else {
            SJLog.e('data is not Map', null, tag: _tag);
          }
          break;
        default:
          throw NoSuchMethodError;
      }
      return true;
    });

    /// 获取流量初始值
    getTrafficSnapshot();
  }

  /// 网络请求
  static Future<SJNetworkResponse> request(
    String url,
    Map? body, {
    SJRequestMethod method = SJRequestMethod.get,
    Map? headers,
    Map? config,
    String? requestId,
  }) async {
    // 参数
    final Map<String, dynamic> arguments = <String, dynamic>{};
    arguments['url'] = url;
    if (body != null) {
      arguments['body'] = body;
    }
    arguments['method'] = method.value;
    if (headers != null) {
      arguments['headers'] = headers;
    }
    if (config != null) {
      arguments['config'] = config;
    }
    if (requestId != null) {
      arguments['requestId'] = requestId;
    } else {
      arguments['requestId'] = UniqueKey().toString();
    }
    // 请求
    Map? result = await _methodChannel.invokeMethod<Map>('request', arguments);
    final SJNetworkResponse response = SJNetworkResponse(
      code: result?.getInt('code') ?? 0,
      error: result?.getString('error') ?? '',
      data: result?.getMap('data') ?? {},
    );
    return response;
  }

  /// 取消请求
  static Future<void> cancelRequestId(String requestId) async {
    final Map<String, dynamic> arguments = <String, dynamic>{};
    arguments['requestId'] = requestId;
    await _methodChannel.invokeMethod('cancelRequestId', arguments);
  }

  /// 网络是否可用
  static Future<bool> isAvailable() async {
    bool? isAvailable = await _methodChannel.invokeMethod<bool>('isAvailable', null);
    SJLog.d('isAvailable() is $isAvailable', null, tag: _tag);
    return isAvailable ?? true;
  }

  /// 获取网络状态
  static Future<SJNetworkState> getNetworkState() async {
    int? value = await _methodChannel.invokeMethod<int>('networkState', null);
    SJLog.d('getNetworkState() is $value', null, tag: _tag);
    return _getNetworkState(value ?? 1);
  }

  /// 网络状态
  static SJNetworkState _getNetworkState(int value) {
    SJNetworkState networkState = SJNetworkState.unknown;
    switch (value) {
      case 0:
        networkState = SJNetworkState.disconnect;
        break;
      case 1:
        networkState = SJNetworkState.unknown;
        break;
      case 2:
        networkState = SJNetworkState.wifi;
        break;
      case 3:
        networkState = SJNetworkState.cellular;
        break;
    }
    return networkState;
  }

  /// 获取流量快照
  static Future<SJTrafficInfo?> getTrafficSnapshot() async {
    if (Platform.isAndroid) {
      final Map? result = await _methodChannel.invokeMethod<Map>('getTrafficSnapshot', null);
      final int? uploaded = result?.getInt('uploaded');
      final int? downloaded = result?.getInt('downloaded');
      if (uploaded != null && downloaded != null) {
        return SJTrafficInfo(
          uploadedBytes: uploaded,
          downloadedBytes: downloaded,
        );
      }
    }
    return null;
  }
}

/// 接口请求
class SJNetworkRequest {
  SJNetworkRequest(
    this.url, {
    this.method = SJRequestMethod.get,
    this.body,
    this.headers,
    this.config,
  }) {
    requestId = UniqueKey().toString();
  }

  late String requestId;
  final String url;
  final SJRequestMethod method;
  final Map? body;
  final Map? headers;
  final Map? config;

  Future<SJNetworkResponse> request() async {
    return await SJNetworkPlugin.request(
      url,
      body,
      method: method,
      headers: headers,
      config: config,
      requestId: requestId,
    );
  }

  void cancel() {
    SJNetworkPlugin.cancelRequestId(requestId);
  }
}

/// 接口响应
class SJNetworkResponse {
  SJNetworkResponse({this.error = '', this.code = 0, required this.data});

  /// 默认是空串
  final String error;

  /// 默认是：0
  final int code;

  /// 数据
  final Map data;
}

/// 流量信息
class SJTrafficInfo {
  SJTrafficInfo({required this.uploadedBytes, required this.downloadedBytes});

  /// 上传流量(字节)
  final int uploadedBytes;

  /// 下载流量(字节)
  final int downloadedBytes;

  /// 总流量(字节)
  int get totalBytes => uploadedBytes + downloadedBytes;

  /// 上传流量(B, KB, MB, GB)
  String get uploadedText => formatBytesToText(uploadedBytes);

  /// 下载流量(B, KB, MB, GB)
  String get downloadedText => formatBytesToText(downloadedBytes);

  /// 总流量(B, KB, MB, GB)
  String get totalText => formatBytesToText(totalBytes);

  /// 格式化流量(B, KB, MB, GB)
  static String formatBytesToText(int bytes) {
    if (bytes < 1024) {
      return '${bytes}B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)}KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / 1024 / 1024).toStringAsFixed(2)}MB';
    }
    return '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(2)}GB';
  }
}
