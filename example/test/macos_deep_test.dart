import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:flutter/services.dart';
import 'package:sijia_base_kit/crash/crash_plugin.dart';
import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_base_kit/utils/task_runner/debounce.dart';
import 'package:sijia_base_kit/utils/task_runner/serial_queue.dart';

const _host = MethodChannel('sj_macos_deep/host');
Future<dynamic> native(String method, [Object? arguments]) {
  return _host.invokeMethod(method, arguments).timeout(const Duration(seconds: 10));
}

String canonical(Object? value) {
  Object? sort(Object? input) {
    if (input is Map) {
      final keys = input.keys.cast<String>().toList()..sort();
      return {for (final key in keys) key: sort(input[key])};
    }
    if (input is List) return input.map(sort).toList();
    if (input is Uint8List) return input.toList();
    return input;
  }

  return jsonEncode(sort(value));
}

bool same(Object? actual, Object? expected) => canonical(actual) == canonical(expected);

Future<void> waitUntil(FutureOr<bool> Function() predicate, {int seconds = 5}) async {
  final watch = Stopwatch()..start();
  while (!await predicate()) {
    if (watch.elapsed.inSeconds >= seconds) {
      throw TimeoutException('condition after ${seconds}s');
    }
    await Future<void>.delayed(const Duration(milliseconds: 35));
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text('sijia_base_kit macOS deep test'))),
    ),
  );
  unawaited(MacDeepRunner().run());
}

class MacDeepRunner with WidgetsBindingObserver {
  final checks = <Map<String, Object?>>[];
  final cases = <Map<String, Object?>>[];
  final lifecycle = <String>[];
  final pluginLifecycle = <bool>[];
  String group = '';

  int get failed => checks.where((check) => check['passed'] == false).length;

  void emit(String event, Map<String, Object?> fields) {
    debugPrintSynchronously('[MACDeep] ${jsonEncode({'event': event, ...fields})}');
  }

  void check(String name, bool passed, [Object? details]) {
    final value = <String, Object?>{
      'case': group,
      'name': name,
      'passed': passed,
      if (details != null) 'details': details.toString(),
    };
    checks.add(value);
    emit('check', value);
  }

  Future<void> test(String name, Future<void> Function() body) async {
    group = name;
    final before = failed;
    final watch = Stopwatch()..start();
    emit('case.start', {'name': name});
    try {
      await body().timeout(const Duration(seconds: 150));
    } catch (error, stack) {
      check('case completed', false, error);
      emit('error', {'name': name, 'error': '$error', 'stack': '$stack'});
    }
    final value = {'name': name, 'passed': before == failed, 'ms': watch.elapsedMilliseconds};
    cases.add(value);
    emit('case.end', value);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    lifecycle.add(state.name);
    emit('lifecycle.flutter', {'state': state.name});
  }

  Future<void> run() async {
    WidgetsBinding.instance.addObserver(this);
    SJPlatformInfo.shared.inBackgroundNotifier.addListener(() {
      pluginLifecycle.add(SJPlatformInfo.shared.inBackground);
      emit('lifecycle.plugin', {'background': SJPlatformInfo.shared.inBackground});
    });
    // Attach before initialization so the initial native foreground event is observed.
    SJBaseKit.initialize();

    await test('startup', () async {
      check(
        'real macOS platform',
        Platform.isMacOS && PlatformOS.isMacOS && !PlatformOS.isIOS && !PlatformOS.isAndroid && !PlatformOS.isHarmonyOS,
      );
      await waitUntil(() => pluginLifecycle.isNotEmpty && pluginLifecycle.last == false, seconds: 5);
      check('platform event channel starts in foreground', pluginLifecycle.last == false, pluginLifecycle);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });

    await test('startup.notification', () async {
      var received = 0;
      final launchListener = SJNotification.addListener((name, _) {
        if (name == 'macos-deep-startup') received++;
      });
      try {
        await native('notice', {
          'name': 'macos-deep-startup',
          'info': {'source': 'deep-test'},
        });
        await waitUntil(() => received == 1, seconds: 5);
        check('native startup notification reaches Dart once', received == 1, received);
      } finally {
        launchListener.cancel();
      }
    });

    await test('cache.values', () async {
      check('missing value is null', await SJCacheManager.read('macos-deep-missing') == null);
      final values = <Object?>[
        '',
        '中文🙂',
        -3,
        7.5,
        true,
        false,
        ['a', 9, null],
        {
          'nested': [
            1,
            {'ok': true},
          ],
        },
        Uint8List.fromList([1, 9, 255]),
      ];
      for (var i = 0; i < values.length; i++) {
        final key = 'macos-deep-value-$i';
        await SJCacheManager.save(key, values[i]);
        final actual = await SJCacheManager.read(key);
        check('round-trip value $i', same(actual, values[i]), actual);
        await SJCacheManager.remove(key);
        check('remove value $i', await SJCacheManager.read(key) == null);
      }
      await SJCacheManager.save('macos-deep-overwrite', 'first');
      await SJCacheManager.save('macos-deep-overwrite', 'second');
      check('last write wins', await SJCacheManager.read('macos-deep-overwrite') == 'second');
      await SJCacheManager.remove('macos-deep-overwrite');
    });

    await test('cache.concurrent', () async {
      const count = 200;
      await Future.wait(List.generate(count, (i) => SJCacheManager.save('macos-deep-$i', {'index': i})));
      final values = await Future.wait(List.generate(count, (i) => SJCacheManager.read('macos-deep-$i')));
      check('200 concurrent writes preserve indexes', List.generate(count, (i) => values[i]['index'] == i).every((ok) => ok));
      await Future.wait(List.generate(count, (i) => SJCacheManager.remove('macos-deep-$i')));
      final empty = await Future.wait(List.generate(count, (i) => SJCacheManager.read('macos-deep-$i')));
      check('200 concurrent removals complete', empty.every((value) => value == null));
    });

    await test('paths.assets', () async {
      final temp = await SJFilePathPlugin.getTemporaryDirectory();
      final documents = await SJFilePathPlugin.getDocumentDirectory();
      final support = await SJFilePathPlugin.getApplicationSupportDirectory();
      check('temporary directory exists', temp != null && await temp.exists(), temp);
      check('documents directory exists', documents != null && await documents.exists(), documents);
      check('support directory exists', support != null && await support.exists(), support);
      check('external storage is unsupported', await SJFilePathPlugin.getExternalStorageDirectory() == null);
      check('external storage list is unsupported', await SJFilePathPlugin.getExternalStorageDirectories() == null);
      check('external cache list is unsupported', await SJFilePathPlugin.getExternalCacheDirectories() == null);
      final assetPath = await SJFilePathPlugin.lookupPathForAsset('assets/images/good.png');
      check('Flutter asset resolves to a file', assetPath.isNotEmpty && await File(assetPath).exists(), assetPath);
      check('missing asset is empty', (await SJFilePathPlugin.lookupPathForAsset('assets/macos-deep-missing')).isEmpty);
    });

    await test('storage.boundaries', () async {
      final storagePath = await SJFileStoragePlugin.getStorageDir();
      final tempPath = await SJFileStoragePlugin.getTempDir();
      check('storage directory is present', storagePath != null && storagePath.isNotEmpty, storagePath);
      check('temporary storage directory is present', tempPath != null && tempPath.isNotEmpty, tempPath);
      if (tempPath != null) {
        final directory = Directory('$tempPath/macos-deep/${DateTime.now().microsecondsSinceEpoch}');
        final file = File('${directory.path}/file.txt');
        try {
          check('nested directory creation', await SJFileStoragePlugin.createDirAtPath(directory.path) && await directory.exists());
          check('existing directory succeeds', await SJFileStoragePlugin.createDirAtPath(directory.path));
          await file.writeAsString('macos-deep', flush: true);
          check('file round-trip', await file.readAsString() == 'macos-deep');
          check('file path is rejected as directory', !await SJFileStoragePlugin.createDirAtPath(file.path));
          check('empty path is rejected', !await SJFileStoragePlugin.createDirAtPath(''));
        } finally {
          if (await directory.parent.exists()) await directory.parent.delete(recursive: true);
        }
      }
    });

    await test('platform.user', () async {
      final platform = await SJPlatformInfo.getPlatformInfo();
      final device = await SJPlatformInfo.getDeviceInfo();
      check('fixed platform channel', platform['channel'] == 'macOS', platform['channel']);
      final version = "${platform['appVersionName']}+${platform['appVersionCode']}";
      check('Flutter and bundle versions match', platform['flutterVersion'] == version, platform['flutterVersion']);
      for (final key in ['appBuildBranch', 'appBuildTime', 'appBuildUser', 'serverEnv']) {
        check('$key is a string', platform[key] is String);
      }
      check('Apple platform identity', platform['deviceBrand'] == 'Apple' && device['deviceBrand'] == 'Apple', device);
      check('system version is consistent', platform['systemVersion'] == device['systemVersion']);
      check('application id is configured', platform['appId'] == 'com.example.sijiaBaseKitExample', platform['appId']);
      check('session and device ids are present', [platform['sessionId'], platform['deviceId']].every((value) => value is String && value.isNotEmpty));
      final before = await SJPlatformInfo.getUserInfo();
      try {
        const item = {
          'id': 874,
          'nickname': '测试',
          'metadata': {
            'sample': [1, false],
          },
        };
        check('user update accepted', await SJPlatformInfo.updateUserInfo(item));
        check('user update round-trips', same(await SJPlatformInfo.getUserInfo(), item));
        check('second user replaces first', await SJPlatformInfo.updateUserInfo({'id': 875}) && same(await SJPlatformInfo.getUserInfo(), {'id': 875}));
      } finally {
        await SJPlatformInfo.updateUserInfo(Map<String, dynamic>.from(before));
      }
    });

    await test('log.crash', () async {
      SJLog.d('macos-deep-debug', {'level': 0}, tag: 'MACDeep');
      SJLog.i('macos-deep-info', {'level': 1}, tag: 'MACDeep');
      SJLog.e('macos-deep-error', {'level': 2}, tag: 'MACDeep');
      SJLog.ut('macos-deep-analytics', {'payload': '中文'}, config: {'debug': true});
      await SJCrashPlugin.post(FlutterErrorDetails(exception: StateError('macos-deep-crash-direct'), stack: StackTrace.current));
      final snapshot = await native('snapshot') as Map;
      check('native log levels are captured', same((snapshot['logs'] as List).map((entry) => entry['level']).toList(), [0, 1, 2]), snapshot['logs']);
      check('native log extra is structured', (snapshot['logs'][0]['extra'] as String).contains('level'));
      check(
        'analytics reaches native bridge',
        same(snapshot['analytics'], [
          {
            'event': 'macos-deep-analytics',
            'extra': {'payload': '中文'},
            'config': {'debug': true},
          },
        ]),
      );
      check('crash reaches native bridge', (snapshot['crashes'] as List).length == 1 && snapshot['crashes'][0]['stack'].toString().isNotEmpty);
    });

    await test('notification.listeners', () async {
      final first = <Map>[];
      final second = <Map>[];
      final a = SJNotification.addListener((name, payload) {
        if (name.startsWith('macos-deep-notice')) first.add(payload);
      });
      final b = SJNotification.addListener((name, payload) {
        if (name.startsWith('macos-deep-notice')) second.add(payload);
      });
      try {
        await SJNotification.sendNotification('macos-deep-notice-dart', {
          'token': '中文',
          'array': [1, false],
        });
        await native('notice', {
          'name': 'macos-deep-notice-native',
          'info': {'native': true},
        });
        await waitUntil(() => first.length >= 2 && second.length >= 2);
        check(
          'two listeners preserve Dart and native payloads',
          same(first, second) &&
              same(first, [
                {
                  'token': '中文',
                  'array': [1, false],
                },
                {'native': true},
              ]),
          first,
        );
        a.cancel();
        await SJNotification.sendNotification('macos-deep-notice-cancel', null);
        await waitUntil(() => second.length >= 3);
        check('cancelled listener stops receiving', first.length == 2 && second.last.isEmpty);
      } finally {
        a.cancel();
        b.cancel();
      }
    });

    await test('network.events', () async {
      final current = await SJNetwork.networkState();
      check('availability agrees with state', await SJNetwork.isAvailable() == (current != SJNetworkState.disconnect), current.name);
      check('traffic snapshot is unsupported on macOS', await SJNetwork.getTrafficSnapshot() == null);
      final changes = <String>[];
      final remove = SJNetwork.addNetworkStateListener((available, state) => changes.add('${state.name}:$available'));
      try {
        await native('network.state', 0);
        await native('network.state', 2);
        await native('network.state', 2);
        await native('network.state', 3);
        await waitUntil(() => changes.length >= 3);
        check('disconnect, wifi and cellular are deduplicated', same(changes, ['disconnect:false', 'wifi:true', 'cellular:true']), changes);
        remove();
        await native('network.state', 0);
        await Future<void>.delayed(const Duration(milliseconds: 120));
        check('removed network listener stops callbacks', changes.length == 3);
      } finally {
        remove();
      }
    });

    await test('network.http', () async {
      final sample = await SJNetwork.request('/macos-deep-default', null);
      check('default macOS delegate returns abc', sample.error == 'abc' && sample.code == 0, sample.error);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final arrived = <String>[];
      server.listen((request) async {
        arrived.add(request.uri.path);
        if (request.uri.path == '/delay') await Future<void>.delayed(const Duration(seconds: 3));
        if (request.uri.path == '/invalid') {
          request.response.write('invalid json');
        } else {
          if (request.uri.path == '/status') request.response.statusCode = 503;
          final body = await utf8.decoder.bind(request).join();
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            jsonEncode({
              'method': request.method,
              'query': request.uri.queryParameters,
              'header': request.headers.value('x-deep'),
              'body': body.isEmpty ? null : jsonDecode(body),
            }),
          );
        }
        await request.response.close();
      });
      final base = 'http://127.0.0.1:${server.port}';
      try {
        check('native URLSession delegate installed', await native('network.install') == true);
        final body = {'ok': true, 'text': '中文'};
        for (final method in SJRequestMethod.values) {
          final response = await SJNetwork.request(
            '$base/echo?query=abc',
            method == SJRequestMethod.get ? null : body,
            method: method,
            headers: {'X-Deep': 'macos'},
            config: {'case': method.value},
          );
          check(
            '${method.value} reaches loopback server',
            response.code == 200 &&
                response.error.isEmpty &&
                same(response.data, {
                  'method': method.value,
                  'query': {'query': 'abc'},
                  'header': 'macos',
                  'body': method == SJRequestMethod.get ? null : body,
                }),
            response.data,
          );
        }
        final status = await SJNetwork.request('$base/status', null);
        check('HTTP 503 maps to http error', status.code == 503 && status.error == 'http', status.error);
        final invalid = await SJNetwork.request('$base/invalid', null);
        check('invalid JSON maps to invalid-json', invalid.code == 200 && invalid.error == 'invalid-json', invalid.error);
        final request = SJNetworkRequest('$base/delay', config: {'case': 'cancel'});
        final future = request.request();
        await waitUntil(() => arrived.contains('/delay'));
        await SJNetwork.cancelRequestId(request.requestId);
        final cancelled = await future;
        final snapshot = await native('snapshot') as Map;
        check('in-flight request is cancelled', cancelled.error == 'cancelled', cancelled.error);
        check(
          'cancel id is namespaced',
          snapshot['cancels'].last == snapshot['requests'].last['id'] && snapshot['cancels'].last.toString().endsWith('_${request.requestId}'),
        );
        check('request config reaches native', same(snapshot['requests'].last['config'], {'case': 'cancel'}));
        check('native HTTP tasks are released', snapshot['pending'] == 0, snapshot['pending']);
      } finally {
        await server.close(force: true);
      }
    });

    await test('dart.utilities', () async {
      final uuids = List.generate(500, (_) => SJUniqueKey.uuid());
      check('500 UUIDs are distinct', uuids.toSet().length == 500);
      final source = <String, dynamic>{
        'nested': {
          'items': ['first', 'second'],
        },
        'bool': 1,
        'int': '42',
      };
      final copy = SJMapParser.copy(source);
      source.setPathValue('nested.items.[0]', 'changed');
      check('deep copy is independent', copy.getPathValue<String>('nested.items.[0]') == 'first');
      check(
        'map and string parsers handle valid and invalid values',
        source.getInt('int') == 42 && source.getBool('bool') == true && 'bad'.toInt() == null && '1.25'.toDouble() == 1.25,
      );
      check('list parser handles missing index and predicate', ['a', 'b'].getOrNull(9) == null && ['a', 'b'].findOrNull((value) => value == 'b') == 'b');
      var calls = 0;
      final once = SJRunOnce();
      final results = await Future.wait(
        List.generate(
          15,
          (i) => once.run(() async {
            calls++;
            await Future<void>.delayed(const Duration(milliseconds: 10));
            return i;
          }),
        ),
      );
      check('run-once shares one result', calls == 1 && results.every((value) => value == 0));
      final queue = SJSerialQueue();
      final order = <int>[];
      await Future.wait(
        List.generate(
          15,
          (i) => queue.add(() async {
            await Future<void>.delayed(const Duration(milliseconds: 1));
            order.add(i);
          }),
        ),
      );
      check('serial queue preserves order', same(order, List.generate(15, (i) => i)) && queue.isIdle);
      final debounce = SJDebounce(delay: const Duration(milliseconds: 20));
      final executed = <int>[];
      for (var i = 0; i < 20; i++) {
        debounce.schedule(() => executed.add(i));
      }
      await waitUntil(() => executed.isNotEmpty);
      check('debounce executes final callback only', same(executed, [19]));
      final model = SJDataModel<int>(0);
      final changes = <int>[];
      final cancel = model.addListenerV2(() => changes.add(model.value));
      model.update(1);
      model.reset();
      cancel();
      model.update(2);
      model.dispose();
      check('data model update/reset/removal works', same(changes, [1, 0]));
    });

    await test('notifications.pressure', () async {
      var removedCalls = 0;
      var keptCalls = 0;
      final keep = SJNotification.addListener((name, _) {
        if (name == 'macos-deep-pressure') keptCalls++;
      });
      try {
        for (var i = 0; i < 300; i++) {
          final listener = SJNotification.addListener((name, _) {
            if (name == 'macos-deep-pressure') removedCalls++;
          });
          listener.cancel();
        }
        for (var i = 0; i < 40; i++) {
          await SJNotification.sendNotification('macos-deep-pressure', {'i': i});
        }
        await waitUntil(() => keptCalls >= 40);
        check('40 notifications survive 300 add/remove cycles', keptCalls == 40 && removedCalls == 0, [keptCalls, removedCalls]);
      } finally {
        keep.cancel();
      }
    });

    await test('platform.lifecycle', () async {
      lifecycle.clear();
      pluginLifecycle.clear();
      check('starts in foreground', SJPlatformInfo.shared.isForeground);
      await native('lifecycle.background');
      await waitUntil(() => lifecycle.contains('hidden') && pluginLifecycle.contains(true));
      check('background transition reaches Flutter and platform plugin', lifecycle.contains('hidden') && pluginLifecycle.contains(true), [lifecycle, pluginLifecycle]);
      await native('lifecycle.foreground');
      await waitUntil(() => lifecycle.contains('resumed') && pluginLifecycle.last == false);
      check('foreground transition resumes Flutter', lifecycle.contains('resumed'), lifecycle);
      check('platform plugin reports background and foreground', same(pluginLifecycle, [true, false]), pluginLifecycle);
    });

    final report = <String, Object?>{
      'platform': Platform.operatingSystem,
      'runtime': Platform.operatingSystemVersion,
      'passed': checks.length - failed,
      'failed': failed,
      'cases': cases,
      'checks': checks,
      'lifecycle': lifecycle,
      'pluginLifecycle': pluginLifecycle,
    };
    final document = await SJFilePathPlugin.getDocumentDirectory();
    await File('${document!.path}/macos-deep-report.json').writeAsString(const JsonEncoder.withIndent('  ').convert(report), flush: true);
    emit('run.finished', {'passed': report['passed'], 'failed': failed, 'cases': cases.length});
  }
}
