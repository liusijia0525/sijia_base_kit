import 'dart:async';
import 'dart:developer';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:sijia_base_kit/crash/crash_plugin.dart';
import 'package:sijia_base_kit/log/log.dart';

/// Crash（Exception）
class SJCrashCollector {
  /// 上报
  /// * [callback] 运行的内容
  static void post<T>(T Function() callback) {
    // Debug不上报
    // if (kDebugMode) {
    //   callback.call();
    //   return;
    // }

    // Isolate
    Isolate.current.addErrorListener(
      RawReceivePort((dynamic pair) {
        var isolateError = pair as List<dynamic>;
        var error = isolateError.first;
        var stackTrace = isolateError.last;
        Zone.current.handleUncaughtError(error, stackTrace);
      }).sendPort,
    );

    // This captures errors reported by the Flutter framework.
    FlutterError.onError = (details) {
      try {
        SJLog.e(
          'errors reported by the Flutter framework',
          {
            "exception": details.exception.toString(),
            "library": details.library ?? "",
            "context": details.context?.toString(),
            "stack": details.stack.toString(),
            "informationCollector": collectorMoreInfo(details),
          },
          tag: 'FlutterException',
        );
      } catch (e) {
        log(e.toString());
      }
      if (details.stack != null) {
        Zone.current.handleUncaughtError(details.exception, details.stack!);
      } else {
        FlutterError.presentError(details);
      }
    };

    // This creates a [Zone] that contains the Flutter application and stablishes
    // an error handler that captures errors and reports them.
    //
    // Using a zone makes sure that as many errors as possible are captured,
    // including those thrown from [Timer]s, microtasks, I/O, and those forwarded
    // from the `FlutterError` handler.
    //
    // More about zones:
    //
    // - https://api.dartlang.org/stable/1.24.2/dart-async/Zone-class.html
    // - https://www.dartlang.org/articles/libraries/zones
    runZonedGuarded(
      () async {
        callback.call();
      },
      (error, stack) {
        SJCrashPlugin.post(FlutterErrorDetails(exception: error, stack: stack));
      },
    );
  }

  /// 收集更多信息
  static String collectorMoreInfo(FlutterErrorDetails errorDetails) {
    try {
      final InformationCollector? collector = errorDetails.informationCollector;
      if (collector == null) {
        return "";
      }
      final StringBuffer informationBuffer = StringBuffer();
      for (final DiagnosticsNode node in collector()) {
        informationBuffer.writeln(node.toStringDeep());
      }
      return informationBuffer.toString();
    } catch (e) {
      return "";
    }
  }
}
