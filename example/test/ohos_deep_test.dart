import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_base_kit/air_transfer/air_transfer_plugin.dart';
import 'package:sijia_base_kit/crash/crash_plugin.dart';
import 'package:sijia_base_kit/log/log_plugin.dart';

const _package = 'sijia_base_kit';
const _host = MethodChannel('sj_deep_test/host');
const _cache = MethodChannel('com.sijia.flutter/CacheMethodChannel');
const _storage = MethodChannel('com.sijia.flutter/FileStorageMethodChannel');

Future<Map<String, dynamic>> _call(String method, [Map<String, dynamic> args = const {}]) async {
  final value = await _host.invokeMapMethod<String, dynamic>(method, args).timeout(const Duration(seconds: 30));
  if (value == null) throw FormatException('$method returned null');
  return value;
}

Future<Object?> _invoke(String method, [Map<String, dynamic> args = const {}]) =>
    _host.invokeMethod<Object?>(method, args).timeout(const Duration(seconds: 30));

Future<Map<String, dynamic>> _bootstrap() async {
  final watch = Stopwatch()..start();
  while (true) {
    try {
      return await _call('bootstrap');
    } on MissingPluginException {
      // The common host attaches immediately after a spawned engine starts.
      if (watch.elapsed > const Duration(seconds: 10)) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}

Object? _canonical(Object? value) {
  if (value is Map) {
    final keys = value.keys.map((key) => key.toString()).toList()..sort();
    return {for (final key in keys) key: _canonical(value[key])};
  }
  if (value is List) return value.map(_canonical).toList();
  return value;
}

bool _same(Object? first, Object? second) => jsonEncode(_canonical(first)) == jsonEncode(_canonical(second));

// Only a cold isolate may use this probe, before SJBaseKit owns the platform
// channel. Await cancellation before establishing the normal plugin listener.
// This distinguishes a real cached native event from ValueNotifier's false default.
Future<bool> _initialPlatformEvent() async {
  final ready = Completer<bool>();
  final subscription = const EventChannel('com.sijia.flutter/PlatformInfoEventChannel').receiveBroadcastStream().listen(
    (Object? event) {
      if (ready.isCompleted) return;
      if (event is Map && event['name'] == 'onEnterForeground') {
        ready.complete(false);
      } else if (event is Map && event['name'] == 'onEnterBackground') {
        ready.complete(true);
      } else {
        ready.completeError(FormatException('Unexpected initial platform event: $event'));
      }
    },
    onError: (Object error, StackTrace stack) {
      if (!ready.isCompleted) ready.completeError(error, stack);
    },
    onDone: () {
      if (!ready.isCompleted) ready.completeError(StateError('Platform stream closed before its initial state'));
    },
  );
  try {
    return await ready.future.timeout(const Duration(seconds: 10));
  } finally {
    await subscription.cancel();
  }
}

class _ListenerTarget {
  _ListenerTarget(this.id);
  final String id;
  int notifications = 0;
  int networks = 0;
  void notification(String name, Map info) {
    notifications++;
  }

  void network(bool available, SJNetworkState state) {
    networks++;
  }
}

class _DeepRunner with WidgetsBindingObserver {
  _DeepRunner(this.bootstrap);
  final Map<String, dynamic> bootstrap;
  final List<Map<String, dynamic>> checks = [];
  final List<Map<String, dynamic>> cases = [];
  final List<Map<String, dynamic>> samples = [];
  final List<Map<String, dynamic>> runs = [];
  final List<Map<String, dynamic>> errors = [];
  final List<WeakReference<_ListenerTarget>> weakTargets = [];
  final List<String> lifecycle = [];
  final List<bool> platformTransitions = [];
  bool? initialNativePlatformState;
  bool _observingPlatform = false;
  Future<void> _records = Future<void>.value();
  HttpServer? _server;
  String _http = '';
  String _case = '';
  int runIndex = 0;
  int _sequence = 0;
  int _tokens = 0;
  bool busy = false;
  String get engineId => bootstrap['engineId'] as String;
  String token(String name) => 'basekit-r$runIndex-$name-${++_tokens}';
  int get passed => checks.where((value) => value['passed'] == true).length;
  int get failed => checks.where((value) => value['passed'] == false).length;

  void event(String name, [Map<String, dynamic> fields = const {}]) {
    final data = <String, dynamic>{
      'package': _package,
      'runIndex': runIndex,
      'engineId': engineId,
      'event': name,
      'sequence': ++_sequence,
      'time': DateTime.now().toIso8601String(),
      ...fields,
    };
    debugPrintSynchronously('[SJDeepTest] ${jsonEncode(data)}');
    _records = _records.then((_) => _host.invokeMethod<void>('recordEvent', data)).catchError((Object error, StackTrace stack) {
      errors.add({'kind': 'recordEvent', 'error': '$error', 'stack': '$stack'});
      checks.add({'package': _package, 'runIndex': runIndex, 'case': _case, 'name': 'native event persistence failed', 'passed': false, 'error': '$error'});
    });
  }

  void check(bool condition, String name, [Map<String, dynamic> details = const {}]) {
    final value = <String, dynamic>{'package': _package, 'runIndex': runIndex, 'case': _case, 'name': name, 'passed': condition, ...details};
    checks.add(value);
    event('check', value);
    if (!condition) throw StateError(name);
  }

  void asyncError(Object error, StackTrace? stack) {
    final value = {'kind': 'async', 'runIndex': runIndex, 'case': _case, 'error': '$error', 'stack': '$stack'};
    errors.add(value);
    final failed = {
      'package': _package,
      'runIndex': runIndex,
      'case': _case,
      'name': 'unexpected async error',
      'passed': false,
      'error': '$error',
      'stack': '$stack',
    };
    checks.add(failed);
    event('check', failed);
    event('async.error', value);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    lifecycle.add(state.name);
    event('lifecycle.${state.name}');
  }

  void _platformChanged() {
    final background = SJPlatformInfo.shared.inBackground;
    platformTransitions.add(background);
    event('platform.changed', {'inBackground': background});
  }

  Future<void> wait(String label, FutureOr<bool> Function() predicate, {int seconds = 12}) async {
    final watch = Stopwatch()..start();
    while (!await Future<bool>.sync(predicate)) {
      if (watch.elapsed > Duration(seconds: seconds)) throw TimeoutException(label);
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
  }

  Future<Map<String, dynamic>> native() => _call('snapshot');
  Map<String, dynamic> state(Map<String, dynamic> value) => Map<String, dynamic>.from(value['packageState'] as Map);
  List<Map> history(Map<String, dynamic> value, String kind) => (state(value)['history'] as List).whereType<Map>().where((e) => e['kind'] == kind).toList();
  int weakAlive() => weakTargets.where((ref) => ref.target != null).length;

  Future<Map<String, dynamic>> snapshot() async => {
    'package': _package,
    'runIndex': runIndex,
    'busy': busy,
    'case': _case,
    'passed': passed,
    'failed': failed,
    'errors': errors,
    'weakTargets': weakTargets.length,
    'weakAlive': weakAlive(),
    'platformInBackground': SJPlatformInfo.shared.inBackground,
    'initialNativePlatformState': initialNativePlatformState,
    'platformTransitions': platformTransitions.toList(),
    'isolateId': developer.Service.getIsolateId(Isolate.current),
    'native': await native(),
  };

  Future<void> _execute(String name, Future<void> Function() body) async {
    _case = name;
    final before = failed;
    final watch = Stopwatch()..start();
    event('case.start', {'id': name});
    try {
      await body().timeout(const Duration(seconds: 100));
    } catch (error, stack) {
      if (failed == before) {
        checks.add({'package': _package, 'runIndex': runIndex, 'case': name, 'name': 'case completed', 'passed': false, 'error': '$error', 'stack': '$stack'});
      }
      event('case.error', {'error': '$error', 'stack': '$stack'});
    }
    final result = {'runIndex': runIndex, 'id': name, 'passed': failed == before, 'elapsedMs': watch.elapsedMilliseconds};
    cases.add(result);
    event('case.end', result);
  }

  Future<void> run({bool pressureOnly = false, int cycles = 30}) async {
    if (busy) return;
    busy = true;
    runIndex++;
    runs.add({'runIndex': runIndex, 'kind': pressureOnly ? 'pressure' : 'full', 'cycles': cycles});
    event('run.start', {'cycles': cycles, 'pressureOnly': pressureOnly});
    try {
      if (!pressureOnly) {
        await _execute('bootstrap.delegates', _configure);
        await _execute('cache.values', _cacheValues);
        await _execute('cache.concurrent', _cacheConcurrent);
        await _execute('paths.assets', _pathsAssets);
        await _execute('storage.boundaries', _storageBoundaries);
        await _execute('platform.user', _platformUser);
        await _execute('log.crash', _logCrash);
        await _execute('notification.listeners', _notifications);
        await _execute('network.state', _networkState);
        await _execute('network.http', _networkHttp);
        await _execute('network.cancel', _networkCancel);
        await _execute('network.errors', _networkErrors);
        await _execute('air_transfer.udp', _airTransferUdp);
        await _execute('engines.broadcast', _engineBroadcast);
        await _execute('engines.pendingDetach', _enginePending);
        await _execute('notification.background', _background);
      }
      await _execute('pressure.gc', () => _pressure(cycles));
      _case = '';
      await _records;
      final report = <String, dynamic>{
        'package': _package,
        'platform': Platform.operatingSystem,
        'sessionId': bootstrap['sessionId'],
        'runIndex': runIndex,
        'runs': runs,
        'passed': passed,
        'failed': failed,
        'checks': checks,
        'cases': cases,
        'asyncErrors': errors,
        'samples': samples,
        'lifecycle': lifecycle,
        'platformInBackground': SJPlatformInfo.shared.inBackground,
        'initialNativePlatformState': initialNativePlatformState,
        'platformTransitions': platformTransitions.toList(),
        'isolateId': developer.Service.getIsolateId(Isolate.current),
        'weakTargets': weakTargets.length,
        'weakAlive': weakAlive(),
        'finalSnapshot': await native(),
      };
      final written = await _call('finish', report);
      event('run.finished', {
        'passed': passed,
        'failed': failed,
        'cases': cases.length,
        'asyncErrors': errors.length,
        ...written,
      });
    } catch (error, stack) {
      asyncError(error, stack);
    } finally {
      busy = false;
    }
  }

  Future<void> _configure() async {
    check(bootstrap['package'] == _package && Platform.operatingSystem == 'ohos', 'real OHOS bootstrap', {'actual': bootstrap});
    await _call('probe.configure');
    if (!_observingPlatform) {
      initialNativePlatformState = await _initialPlatformEvent();
      check(initialNativePlatformState == false, 'cold native platform subscription replays foreground', {
        'nativeInitialState': initialNativePlatformState,
      });
      SJPlatformInfo.shared.inBackgroundNotifier.addListener(_platformChanged);
      _observingPlatform = true;
      event('platform.initial', {'nativeInBackground': initialNativePlatformState});
    }
    SJBaseKit.initialize();
    check(!SJPlatformInfo.shared.inBackground, 'root platform notifier is foreground after subscription');
    final current = state(await native());
    check(
      current['configured'] == true && current['networkDelegateConfigured'] == true && current['networkMode'] == 'http',
      'test delegate is configured for actual HTTP',
      {'actual': current['networkMode']},
    );
    if (_server == null) {
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      _http = 'http://127.0.0.1:${_server!.port}';
      _server!.listen((request) => unawaited(_serve(request)));
    }
    check(await Directory(bootstrap['filesDir'] as String).exists(), 'native filesDir exists');
    event('http.ready', {'baseUrl': _http});
  }

  Future<void> _serve(HttpRequest request) async {
    try {
      if (request.uri.path == '/delay') await Future<void>.delayed(const Duration(milliseconds: 2500));
      if (request.uri.path == '/drop') {
        (await request.response.detachSocket()).destroy();
        return;
      }
      final text = await utf8.decoder.bind(request).join();
      if (request.uri.path == '/invalid') {
        request.response.write('not-json');
      } else {
        if (request.uri.path == '/status') request.response.statusCode = 503;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'method': request.method,
            'path': request.uri.path,
            'query': request.uri.queryParameters,
            'header': request.headers.value('x-deep') ?? '',
            'body': text.isEmpty ? <String, dynamic>{} : jsonDecode(text),
          }),
        );
      }
      await request.response.close();
    } on Object catch (error) {
      // Cancelling a real HTTP connection can close its server-side response.
      if (request.uri.path != '/delay' && request.uri.path != '/drop') asyncError(error, StackTrace.current);
    }
  }

  Future<void> _cacheValues() async {
    final values = <Object?>[
      '鸿蒙✅',
      0,
      false,
      1.25,
      Uint8List.fromList([0, 128, 255]),
      {
        'enabled': false,
        'list': [
          1,
          null,
          'two',
          {'nested': true},
        ],
      },
    ];
    final key = token('cache');
    try {
      for (final value in values) {
        await SJCacheManager.save(key, value);
        check(_same(await SJCacheManager.read(key), value), 'cache preserves value and type shape', {'type': '${value.runtimeType}'});
      }
      check(await _cache.invokeMethod<bool>('memory_save', {'key': '', 'data': 1}) == false, 'empty cache key rejected');
      final before = await SJCacheManager.read(key);
      check(
        await _cache.invokeMethod<bool>('memory_save', {'key': key, 'data': null}) == false && _same(await SJCacheManager.read(key), before),
        'invalid null save does not overwrite existing value',
      );
    } finally {
      await SJCacheManager.remove(key);
    }
    check(await SJCacheManager.read(key) == null, 'cache remove and missing read');
    await SJCacheManager.remove(key);
  }

  Future<void> _cacheConcurrent() async {
    final prefix = token('parallel');
    final keys = List.generate(48, (i) => '$prefix-$i');
    try {
      await Future.wait([
        for (var i = 0; i < keys.length; i++) SJCacheManager.save(keys[i], {'index': i, 'valid': false}),
      ]);
      final values = await Future.wait(keys.map(SJCacheManager.read));
      check(List.generate(keys.length, (i) => _same(values[i], {'index': i, 'valid': false})).every((v) => v), '48 concurrent keys remain isolated');
      await Future.wait(List.generate(24, (i) => SJCacheManager.save(keys.first, i)));
      final result = await SJCacheManager.read(keys.first);
      check(result is int && result >= 0 && result < 24, 'same-key racing write returns a complete submitted value');
    } finally {
      await Future.wait(keys.map(SJCacheManager.remove));
    }
    check((await Future.wait(keys.map(SJCacheManager.read))).every((v) => v == null), 'concurrent removals clear all test keys');
  }

  Future<void> _pathsAssets() async {
    for (final dir in [
      await SJFilePathPlugin.getTemporaryDirectory(),
      await SJFilePathPlugin.getDocumentDirectory(),
      await SJFilePathPlugin.getApplicationSupportDirectory(),
    ]) {
      check(dir != null && dir.path.startsWith('/') && await dir.exists(), 'plugin returns an existing absolute private directory', {'path': dir?.path});
      final file = File('${dir!.path}/${token('path')}.txt');
      try {
        await file.writeAsString('鸿蒙');
        check(await file.readAsString() == '鸿蒙', 'returned directory is writable');
      } finally {
        if (await file.exists()) await file.delete();
      }
    }
    check(
      await SJFilePathPlugin.getExternalStorageDirectory() == null &&
          await SJFilePathPlugin.getExternalStorageDirectories() == null &&
          await SJFilePathPlugin.getExternalCacheDirectories() == null,
      'OHOS external-volume APIs explicitly return null',
    );
    final bundled = await rootBundle.load('assets/images/good.png');
    final original = bundled.buffer.asUint8List(bundled.offsetInBytes, bundled.lengthInBytes);
    final paths = await Future.wait(List.generate(8, (_) => SJFilePathPlugin.lookupPathForAsset('assets/images/good.png')));
    for (final path in paths) {
      check(path.startsWith('/') && listEquals(await File(path).readAsBytes(), original), 'actual extracted Flutter asset equals bundled bytes');
    }
    for (final path in ['', '../assets/images/good.png', '/assets/images/good.png', 'assets/missing.txt', 'assets//images/good.png']) {
      check(await SJFilePathPlugin.lookupPathForAsset(path) == '', 'invalid/missing asset produces empty path', {'input': path});
    }
    check(
      await SJFilePathPlugin.lookupPathForAsset('assets/images/good.png', package: 'missing_deep_package') == '',
      'missing package asset is not substituted by app asset',
    );
  }

  Future<void> _storageBoundaries() async {
    final work = await SJFileStoragePlugin.getStorageDir();
    final temp = await SJFileStoragePlugin.getTempDir();
    check(
      work != null && temp != null && temp.startsWith('$work/') && await Directory(work).exists() && await Directory(temp).exists(),
      'work/temp directories exist and retain module relationship',
      {'work': work, 'temp': temp},
    );
    final test = Directory('$temp/${token('storage')}');
    try {
      check(await SJFileStoragePlugin.createDirAtPath('${test.path}/nested/child'), 'recursive create succeeds');
      check(await SJFileStoragePlugin.createDirAtPath('${test.path}/nested/child'), 'existing directory create is idempotent');
      final file = File('${test.path}/file');
      await file.writeAsString('preserve');
      check(
        !await SJFileStoragePlugin.createDirAtPath(file.path) &&
            !await SJFileStoragePlugin.createDirAtPath('${file.path}/child') &&
            await file.readAsString() == 'preserve',
        'file collision is rejected without modifying the file',
      );
      check(await _storage.invokeMethod<bool>('createDirAtPath', {'path': ''}) == false, 'empty directory path rejected');
      for (final entry in {
        'deep/valid': true,
        '测试/子': true,
        '': false,
        '../escape': false,
        'a/../b': false,
        '/absolute': false,
        'a//b': false,
        r'a\b': false,
      }.entries) {
        check(await _invoke('probe.relativePath', {'path': entry.key}) == entry.value, 'actual module path validator boundary', {'input': entry.key});
      }
    } finally {
      if (await test.exists()) await test.delete(recursive: true);
    }
  }

  Future<void> _platformUser() async {
    final first = await SJPlatformInfo.getPlatformInfo();
    final second = await SJPlatformInfo.getPlatformInfo();
    for (final field in [
      'appId',
      'appName',
      'appVersionName',
      'flutterVersion',
      'deviceId',
      'sessionId',
      'deviceBrand',
      'deviceModel',
      'systemName',
      'systemVersion',
    ]) {
      check(first[field] is String && (first[field] as String).isNotEmpty, 'platform field is populated', {'field': field, 'value': first[field]});
    }
    check(
      first['appVersionCode'] is int && first['isDebug'] is bool && first['deviceId'] == second['deviceId'] && first['sessionId'] == second['sessionId'],
      'native app metadata types and IDs are stable',
    );
    final device = await SJPlatformInfo.getDeviceInfo();
    check(['deviceBrand', 'deviceModel', 'systemName', 'systemVersion'].every((k) => first[k] == device[k]), 'platform/device endpoints agree');
    final before = await SJPlatformInfo.getUserInfo();
    final user = <String, dynamic>{
      'id': runIndex + 700,
      'public_id': token('user'),
      'nickname': '鸿蒙',
      'nested': {
        'enabled': false,
        'values': [1, null, 'two'],
      },
    };
    try {
      check(await SJPlatformInfo.updateUserInfo(user), 'native user update acknowledged');
      check(_same(await SJPlatformInfo.getUserInfo(), user), 'user information roundtrip preserves nested data');
      final copied = await SJPlatformInfo.getUserInfo();
      copied['id'] = -1;
      check(_same(await SJPlatformInfo.getUserInfo(), user), 'mutating returned Dart map cannot alter native user state');
    } finally {
      await SJPlatformInfo.updateUserInfo(Map<String, dynamic>.from(before));
    }
  }

  Future<void> _logCrash() async {
    final id = token('log');
    for (final level in SJLogLevel.values) {
      await SJLogPlugin.log(level, '$id-${level.value}', jsonEncode({'enabled': false, 'n': 3}), tag: id, tag1: 'one', tag2: 'two', tag3: 'three');
    }
    await SJLogPlugin.ut(
      '$id-ut',
      {
        'list': [1, null, false],
      },
      config: {'local': true},
    );
    final exception = StateError('$id-intentional-callback');
    await SJCrashPlugin.post(FlutterErrorDetails(exception: exception, stack: StackTrace.current));
    final value = await native();
    final logs = history(value, 'log').where((e) => e['tag'] == id).toList();
    check(logs.length == 3 && listEquals(logs.map((e) => e['level']).toList(), [0, 1, 2]), 'actual native LogDelegate receives three levels once');
    check(
      logs.every(
        (e) => e['tag1'] == 'one' && e['tag2'] == 'two' && e['tag3'] == 'three' && _same(jsonDecode(e['extra'] as String), {'enabled': false, 'n': 3}),
      ),
      'log tags and JSON extra preserved',
    );
    final ut = history(value, 'ut').where((e) => e['event'] == '$id-ut').toList();
    check(
      ut.length == 1 &&
          _same(ut.single['extra'], {
            'list': [1, null, false],
          }) &&
          _same(ut.single['config'], {'local': true}),
      'native analytics delegate receives extra/config once',
    );
    final crashes = history(value, 'crash').where((e) => e['exception'] == '$exception').toList();
    check(
      crashes.length == 1 && '${crashes.single['stack']}'.contains('ohos_deep_test.dart'),
      'actual CrashDelegate receives exact exception and stack without process crash',
    );
  }

  Future<void> _notifications() async {
    final name = token('notification');
    final received = <String>[];
    late SJNotificationListener self;
    self = SJNotificationPlugin.addListener((key, info) {
      if (key == name) {
        received.add('self');
        self.cancel();
      }
    });
    final keep = SJNotificationPlugin.addListener((key, info) {
      if (key == name) {
        check(
          _same(info, {
            'enabled': false,
            'list': [1, null, 'two'],
          }),
          'notification payload preserved',
        );
        received.add('keep');
      }
    });
    try {
      await SJNotificationPlugin.sendNotification(name, {
        'enabled': false,
        'list': [1, null, 'two'],
      });
      await wait('both listeners receive', () => received.length == 2);
      await _invoke('probe.notify', {
        'name': name,
        'info': {
          'enabled': false,
          'list': [1, null, 'two'],
        },
      });
      await wait('self cancellation retained only the other listener', () => received.length == 3);
      check(listEquals(received, ['self', 'keep', 'keep']), 'notification listener cancellation during dispatch is isolated');
      keep.cancel();
      keep.cancel();
      await _invoke('probe.notify', {'name': name, 'info': {}});
      await _call('snapshot');
      check(received.length == 3, 'removed listener is not invoked again');
      final nativeRecords = history(await native(), 'notification').where((e) => e['name'] == name).toList();
      check(nativeRecords.length == 3, 'native NotificationDelegate sees each send independently of Dart listener removal');
    } finally {
      self.cancel();
      keep.cancel();
    }
  }

  Future<void> _networkState() async {
    final reset = Completer<void>();
    final removeReset = SJNetworkPlugin.addNetworkStateListener((available, state) {
      if (state == SJNetworkState.unknown && !reset.isCompleted) reset.complete();
    });
    try {
      await _invoke('probe.networkState', {'available': false, 'state': 0});
      await _invoke('probe.networkState', {'available': true, 'state': 1});
      await reset.future.timeout(const Duration(seconds: 8));
    } finally {
      removeReset();
    }
    final values = <List<Object>>[];
    void listener(bool available, SJNetworkState state) {
      values.add([available, state.value]);
    }

    final remove = SJNetworkPlugin.addNetworkStateListener(listener);
    try {
      for (final entry in [
        [true, 2],
        [true, 3],
        [false, 0],
      ]) {
        await _invoke('probe.networkState', {'available': entry[0], 'state': entry[1]});
        await wait('network callback ${entry[1]}', () => values.any((v) => _same(v, entry)));
        check(
          await SJNetworkPlugin.isAvailable() == entry[0] && (await SJNetworkPlugin.getNetworkState()).value == entry[1],
          'network query agrees with real emitted delegate state',
        );
      }
      check(
        _same(values, [
          [true, 2],
          [true, 3],
          [false, 0],
        ]),
        'network changes delivered in order once',
      );
      await _invoke('probe.networkState', {'available': false, 'state': 0});
      await _call('snapshot');
      check(values.length == 3, 'identical network type event is coalesced');
      remove();
      SJNetworkPlugin.removeNetworkStateListener(listener);
      await _invoke('probe.networkState', {'available': true, 'state': 2});
      await _call('snapshot');
      check(values.length == 3, 'removed network listener is not invoked');
      check(await SJNetworkPlugin.getTrafficSnapshot() == null, 'OHOS traffic snapshot explicitly unsupported by shared Dart API');
    } finally {
      remove();
    }
  }

  Future<void> _networkHttp() async {
    for (final method in SJRequestMethod.values) {
      final id = token('http');
      final body = {
        'id': id,
        'enabled': false,
        'list': [1, null, 'two'],
      };
      final response = await SJNetworkPlugin.request(
        '$_http/echo?token=$id',
        body,
        method: method,
        headers: {'x-deep': id},
        config: {'tag': id},
        requestId: id,
      ).timeout(const Duration(seconds: 10));
      check(
        response.error.isEmpty &&
            response.code == 200 &&
            response.data['method'] == method.value &&
            response.data['header'] == id &&
            (response.data['query'] as Map)['token'] == id,
        'real loopback HTTP method/header/query roundtrip',
        {'method': method.value, 'response': response.data, 'error': response.error},
      );
      if (method != SJRequestMethod.get) check(_same(response.data['body'], body), 'real HTTP JSON body preserves all values');
      final requests = history(await native(), 'request').where((e) => '${e['requestId']}'.endsWith('_$id')).toList();
      check(
        requests.length == 1 && _same(requests.single['config'], {'tag': id}) && _same(requests.single['body'], body),
        'native NetworkDelegate receives body/config and namespaced ID once',
      );
    }
  }

  Future<void> _networkCancel() async {
    final id = token('cancel');
    final response = SJNetworkPlugin.request('$_http/delay', {'token': id}, method: SJRequestMethod.post, requestId: id);
    await wait('native delayed request pending', () async => history(await native(), 'request').any((e) => '${e['requestId']}'.endsWith('_$id')));
    await SJNetworkPlugin.cancelRequestId(id);
    final result = await response.timeout(const Duration(seconds: 8));
    check(result.code == -999 && result.error == 'deep-test-cancelled', 'actual delayed HTTP cancel settles the pending request');
    final cancellations = history(await native(), 'cancel').where((e) => '${e['requestId']}'.endsWith('_$id')).toList();
    check(
      cancellations.length == 1 && cancellations.single['matched'] == true && state(await native())['networkPending'] == 0,
      'cancel targets the matching native namespaced request and clears pending',
    );
    await SJNetworkPlugin.cancelRequestId('$id-missing');
  }

  Future<void> _networkErrors() async {
    for (final path in ['status', 'invalid', 'drop']) {
      final response = await SJNetworkPlugin.request('$_http/$path', {}).timeout(const Duration(seconds: 10));
      check(response.error.isNotEmpty, 'HTTP/error body returns explicit network error', {'path': path, 'code': response.code, 'error': response.error});
      if (path == 'status') check(response.code == 503, 'HTTP error status preserved');
    }
    try {
      await _invoke('probe.networkMode', {'mode': 'throw'});
      final thrown = await SJNetworkPlugin.request('$_http/echo', {});
      check(thrown.error.contains('delegate request failed'), 'real delegate exception becomes explicit response');
      await _invoke('probe.networkMode', {'mode': 'duplicate'});
      final id = token('duplicate');
      final duplicate = await SJNetworkPlugin.request('$_http/echo', {}, requestId: id);
      check(
        duplicate.code == 200 && history(await native(), 'duplicateCallback').where((e) => '${e['requestId']}'.endsWith('_$id')).length == 1,
        'native duplicate callback attempt is exercised without another Dart completion',
      );
      await _invoke('probe.networkDelegate', {'enabled': false});
      final missing = await SJNetworkPlugin.request('$_http/echo', {});
      check(missing.error.contains('delegate is null'), 'deliberately absent delegate is an explicit failure response, not a skipped success');
    } finally {
      await _invoke('probe.networkMode', {'mode': 'http'});
      await _invoke('probe.networkDelegate', {'enabled': true});
    }
  }

  Future<void> _airTransferUdp() async {
    final prefix = token('udp');
    final received = <String, List<Map<String, dynamic>>>{};
    final listener = SJNotificationPlugin.addListener((name, info) {
      final value = info['token'];
      if (name == 'AirTransferServer' && value is String && value.startsWith(prefix)) {
        received.putIfAbsent(value, () => []).add(Map<String, dynamic>.from(info));
      }
    });
    RawDatagramSocket? sender;
    AirTransferSubscription? first;
    AirTransferSubscription? second;
    String? child;
    Map<String, dynamic> payload(String suffix) => {
      'name': 'AirTransferServer',
      'token': '$prefix-$suffix',
      'nested': {
        'enabled': false,
        'empty': null,
        'values': [1, null, false, '鸿蒙'],
      },
    };
    void send(List<int> bytes) {
      check(sender!.send(bytes, InternetAddress.loopbackIPv4, 9696) == bytes.length, 'actual loopback UDP datagram submitted in full');
    }

    Future<void> sendAndCheck(String suffix) async {
      final frame = payload(suffix);
      final id = frame['token'] as String;
      send(utf8.encode(jsonEncode(frame)));
      await wait('native UDP packet delivered through notification channel', () => (received[id]?.length ?? 0) > 0);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      check(
        received[id]!.length == 1 && _same(received[id]!.single, frame),
        'one native UDP packet yields exactly one notification with the complete payload',
        {'token': id, 'received': received[id]},
      );
    }

    try {
      sender = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
      first = await AirTransferPlugin.startBroadcastReceiver();
      second = await AirTransferPlugin.startBroadcastReceiver();
      check(
        first.started && second.started && first.ticket > 0 && second.ticket > 0 && first.ticket != second.ticket,
        'two native UDP starts return distinct active tickets on the real port',
        {'first': first.ticket, 'second': second.ticket},
      );
      check(
        !await AirTransferPlugin.stopBroadcastReceiver(0) && !await AirTransferPlugin.stopBroadcastReceiver(-1),
        'invalid UDP tickets cannot release active subscriptions',
      );

      child = await _child();
      check(
        await _invoke('probe.childAction', {'engineId': child, 'action': 'udpStop', 'ticket': second.ticket}) == false,
        'another engine cannot stop a root-owned UDP ticket',
      );
      final retired = child;
      child = null;
      await _destroy(retired);
      await sendAndCheck('two-tickets');

      // Exercise malformed JSON on the actual socket, then prove the same
      // native receiver continues decoding the next well-formed datagram.
      send(utf8.encode('{"name":"AirTransferServer","token":"$prefix-malformed",,,}'));
      await sendAndCheck('after-malformed');
      check(!received.containsKey('$prefix-malformed'), 'malformed UDP JSON produces no notification');

      check(await AirTransferPlugin.stopBroadcastReceiver(first.ticket), 'first UDP ticket stops successfully');
      check(!await AirTransferPlugin.stopBroadcastReceiver(first.ticket), 'repeated UDP stop reports false');
      await sendAndCheck('one-ticket');
      check(await AirTransferPlugin.stopBroadcastReceiver(second.ticket), 'last UDP ticket stops successfully');
      check(!await AirTransferPlugin.stopBroadcastReceiver(second.ticket), 'last stopped UDP ticket cannot be reused');
      final stopped = payload('all-stopped');
      send(utf8.encode(jsonEncode(stopped)));
      await Future<void>.delayed(const Duration(milliseconds: 350));
      check(!received.containsKey(stopped['token']), 'UDP packets are not dispatched after all tickets stop');
    } finally {
      try {
        if (child != null) await _destroy(child);
      } finally {
        try {
          await Future.wait([
            if (first != null && first.ticket > 0) AirTransferPlugin.stopBroadcastReceiver(first.ticket),
            if (second != null && second.ticket > 0) AirTransferPlugin.stopBroadcastReceiver(second.ticket),
          ]);
        } finally {
          sender?.close();
          listener.cancel();
        }
      }
    }
  }

  Future<String> _child() async {
    final created = await _call('createEngine');
    final id = created['engineId'] as String;
    await wait('child actual Dart bootstrap', () async => history(await native(), 'child').any((e) => e['engineId'] == id && e['type'] == 'ready'));
    return id;
  }

  Future<Map<String, dynamic>> _childPlatform(String id) async {
    final value = await _invoke('probe.childAction', {'engineId': id, 'action': 'platformSnapshot'});
    return Map<String, dynamic>.from(value as Map);
  }

  Future<void> _destroy(String id) async {
    await _invoke('destroyEngine', {'engineId': id});
    await wait(
      'actual native engine destroy callback',
      () async => ((await native())['engines'] as List).whereType<Map>().any((e) => e['engineId'] == id && e['destroyCount'] == 1),
    );
    await _call('collect');
    await wait('child engine/plugin weak references cleared', () async {
      final value = await native();
      return !(value['engineAliveIds'] as List).contains(id) &&
          !(value['pluginRefs'] as List).whereType<Map>().any((e) => e['engineId'] == id && e['alive'] == true);
    }, seconds: 20);
    check(true, 'actual child engine and plugin WeakRefs released', {'engineId': id});
  }

  Future<void> _engineBroadcast() async {
    final child = await _child();
    final name = token('fanout');
    var rootCount = 0;
    final listener = SJNotificationPlugin.addListener((key, info) {
      if (key == name) rootCount++;
    });
    try {
      final initialPlatform = await _childPlatform(child);
      check(
        initialPlatform['initialNativeInBackground'] == false && initialPlatform['inBackground'] == false && _same(initialPlatform['transitions'], <bool>[]),
        'new foreground child receives cached native platform state before transitions',
        {'engineId': child, 'platform': initialPlatform},
      );
      await _invoke('probe.notify', {
        'name': name,
        'info': {'token': name, 'enabled': false},
      });
      await wait(
        'two real engines receive one notification',
        () async =>
            rootCount == 1 &&
            history(await native(), 'child').where((e) => e['engineId'] == child && e['type'] == 'notification' && e['name'] == name).length == 1,
      );
      check(rootCount == 1, 'root/child notification fanout once each');
      final shared = token('shared-cache');
      await SJCacheManager.save(shared, {'value': 17});
      try {
        check(
          _same(await _invoke('probe.childAction', {'engineId': child, 'action': 'cacheRead', 'key': shared}), {'value': 17}),
          'native memory cache is shared across actual engines',
        );
      } finally {
        await SJCacheManager.remove(shared);
      }
      await _invoke('probe.childAction', {'engineId': child, 'action': 'removeListeners'});
      final before = history(await native(), 'child').where((e) => e['engineId'] == child && e['type'] == 'notification').length;
      await _invoke('probe.notify', {'name': '$name-removed', 'info': {}});
      await _call('snapshot');
      check(
        history(await native(), 'child').where((e) => e['engineId'] == child && e['type'] == 'notification').length == before,
        'child listener removal prevents later callbacks',
      );
    } finally {
      listener.cancel();
      await _destroy(child);
    }
  }

  Future<void> _enginePending() async {
    final child = await _child();
    final id = token('child-pending');
    try {
      await _invoke('probe.childAction', {'engineId': child, 'action': 'pendingRequest', 'url': '$_http/delay', 'requestId': id});
      await wait(
        'child request reached actual native delegate',
        () async => history(await native(), 'request').any((e) => '${e['requestId']}'.endsWith('_$id')),
      );
    } finally {
      await _destroy(child);
    }
    check(state(await native())['networkPending'] == 0, 'engine detach cancels native pending HTTP work');
    final matches = history(await native(), 'cancel').where((e) => '${e['requestId']}'.endsWith('_$id')).toList();
    check(matches.length == 1 && matches.single['matched'] == true, 'detach invokes cancellation on the exact captured delegate request');
  }

  Future<void> _background() async {
    final child = await _child();
    final name = token('background');
    var count = 0;
    final listener = SJNotificationPlugin.addListener((key, info) {
      if (key == name) count++;
    });
    final before = lifecycle.length;
    final platformBefore = platformTransitions.length;
    try {
      final initialChild = await _childPlatform(child);
      check(
        !SJPlatformInfo.shared.inBackground &&
            initialChild['initialNativeInBackground'] == false &&
            initialChild['inBackground'] == false &&
            _same(initialChild['transitions'], <bool>[]),
        'root and new child begin real background test with cached foreground',
        {'child': initialChild},
      );
      await _invoke('probe.notifyAfter', {
        'name': name,
        'info': {'token': name},
        'delayMillis': 900,
      });
      final result = await _call('backgroundRoundTrip', {'holdMillis': 1600});
      await wait('scheduled native notification delivered through actual lifecycle cycle', () => count == 1);
      await wait('root and child platform notifiers observe background then foreground', () async {
        final childState = await _childPlatform(child);
        return platformTransitions.length - platformBefore >= 2 && (childState['transitions'] as List).length >= 2;
      });
      final states = lifecycle.skip(before).toList();
      check(
        result.isNotEmpty && states.any((v) => v == 'paused' || v == 'hidden') && states.contains('resumed'),
        'real OS background/resume observed by Dart',
        {'native': result, 'dart': states},
      );
      check(count == 1, 'native notification survives real background/resume once');
      final rootChanges = platformTransitions.skip(platformBefore).toList();
      final childState = await _childPlatform(child);
      check(_same(rootChanges, <bool>[true, false]), 'root platform state changes once per real App transition', {'states': rootChanges});
      check(
        _same(childState['transitions'], <bool>[true, false]) && childState['inBackground'] == false,
        'child platform state changes once per real App transition',
        {'engineId': child, 'platform': childState},
      );

      // A second real OS round trip verifies listener removal independently of
      // the first cycle's exact [background, foreground] delivery assertions.
      await _invoke('probe.childAction', {'engineId': child, 'action': 'removePlatformListener'});
      final removed = await _childPlatform(child);
      final secondBefore = platformTransitions.length;
      check(removed['listening'] == false, 'child platform listener removal acknowledged');
      await _call('backgroundRoundTrip', {'holdMillis': 1600});
      await wait('root platform observes second actual App round trip', () => platformTransitions.length - secondBefore >= 2);
      final secondRootChanges = platformTransitions.skip(secondBefore).toList();
      final afterRemoval = await _childPlatform(child);
      check(
        _same(secondRootChanges, <bool>[true, false]),
        'remaining root platform listener stays active after child listener removal',
        {'states': secondRootChanges},
      );
      check(
        afterRemoval['listening'] == false && afterRemoval['inBackground'] == false && _same(afterRemoval['transitions'], removed['transitions']),
        'removed child platform listener receives no later real lifecycle callbacks',
        {'before': removed, 'after': afterRemoval},
      );
    } finally {
      listener.cancel();
      await _destroy(child);
    }
  }

  void _removedTargets(int count) {
    for (var index = 0; index < count; index++) {
      final target = _ListenerTarget(token('weak'));
      weakTargets.add(WeakReference(target));
      final subscription = SJNotificationPlugin.addListener(target.notification);
      final cancelNetwork = SJNetworkPlugin.addNetworkStateListener(target.network);
      subscription.cancel();
      cancelNetwork();
    }
  }

  Future<void> _checkpoint(String phase, int cycle) async {
    await _call('collect');
    await wait('removed listener targets clear after external actual Dart GC', () => weakAlive() == 0, seconds: 20);
    final value = await native();
    check(
      _same(value['engineAliveIds'], [engineId]) && (value['managedChildren'] as num) == 0 && state(value)['networkPending'] == 0,
      'only actual root remains after cleanup/GC',
      {'phase': phase, 'cycle': cycle, 'native': value['engineAliveIds'], 'pending': state(value)['networkPending']},
    );
    check(
      !(value['pluginRefs'] as List).whereType<Map>().any((e) => e['engineId'] != engineId && e['alive'] == true),
      'retired child plugin weak references are zero',
    );
    final sample = <String, dynamic>{
      'package': _package,
      'runIndex': runIndex,
      'phase': phase,
      'cycle': cycle,
      'weakTargets': weakTargets.length,
      'weakAlive': weakAlive(),
      'cacheEntries': state(value)['cacheEntries'],
      for (final key in ['engineCreated', 'engineDestroyed', 'engineAliveIds', 'managedChildren', 'pssKb', 'nativeAllocatedBytes']) key: value[key],
    };
    samples.add(sample);
    event('checkpoint', sample);
  }

  Future<void> _pressure(int cycles) async {
    await _checkpoint('baseline', 0);
    for (var cycle = -4; cycle <= cycles; cycle++) {
      final warmup = cycle <= 0;
      final key = token('pressure');
      try {
        await Future.wait(
          List.generate(
            8,
            (i) => SJCacheManager.save('$key-$i', {
              'index': i,
              'list': [1, null, false],
            }),
          ),
        );
        final value = await SJCacheManager.read('$key-3');
        check(
          _same(value, {
            'index': 3,
            'list': [1, null, false],
          }),
          'pressure cache roundtrip',
          {'cycle': cycle, 'warmup': warmup},
        );
        var called = 0;
        final listener = SJNotificationPlugin.addListener((name, info) {
          if (name == key) called++;
        });
        try {
          await SJNotificationPlugin.sendNotification(key, {'value': false});
          await wait('pressure notification', () => called == 1);
        } finally {
          listener.cancel();
        }
        check(called == 1, 'pressure notification delivered once', {'cycle': cycle});
        final response = await SJNetworkPlugin.request('$_http/echo', {'cycle': cycle}, method: SJRequestMethod.post);
        check(response.code == 200 && _same(response.data['body'], {'cycle': cycle}), 'pressure real HTTP response', {'cycle': cycle});
        _removedTargets(8);
        if (cycle > 0 && cycle % 10 == 0) await _destroy(await _child());
      } finally {
        await Future.wait(List.generate(8, (i) => SJCacheManager.remove('$key-$i')));
      }
      if (cycle == 0) await _checkpoint('warmup', 0);
      if (cycle > 0 && (cycle % 10 == 0 || cycle == cycles)) await _checkpoint('measured', cycle);
    }
  }
}

@pragma('vm:entry-point')
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Color(0xffffffff),
        child: Center(child: Text('sijia_base_kit · OHOS deep tests', textDirection: TextDirection.ltr)),
      ),
    ),
  );
  unawaited(_startRoot());
}

Future<void> _startRoot() async {
  final bootstrap = await _bootstrap();
  final runner = _DeepRunner(bootstrap);
  WidgetsBinding.instance.addObserver(runner);
  FlutterError.onError = (details) {
    runner.asyncError(details.exception, details.stack);
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    runner.asyncError(error, stack);
    return false;
  };
  _host.setMethodCallHandler((call) async {
    if (call.method == 'runAll') {
      final started = !runner.busy;
      if (started) unawaited(runner.run());
      return {'started': started, 'runIndex': runner.runIndex};
    }
    throw MissingPluginException(call.method);
  });
  developer.registerExtension('ext.sj_deep_test.runAll', (method, args) async {
    if (!runner.busy) unawaited(runner.run());
    return developer.ServiceExtensionResponse.result(jsonEncode({'package': _package, 'busy': runner.busy, 'runIndex': runner.runIndex}));
  });
  developer.registerExtension(
    'ext.sj_deep_test.snapshot',
    (method, args) async => developer.ServiceExtensionResponse.result(jsonEncode(await runner.snapshot())),
  );
  developer.registerExtension('ext.sj_deep_test.pressure', (method, args) async {
    final started = !runner.busy;
    if (started) unawaited(runner.run(pressureOnly: true, cycles: (int.tryParse(args['cycles'] ?? '') ?? 30).clamp(1, 100)));
    return developer.ServiceExtensionResponse.result(jsonEncode({'started': started, 'runIndex': runner.runIndex}));
  });
  developer.registerExtension(
    'ext.sj_deep_test.heap',
    (method, args) async => developer.ServiceExtensionResponse.result(jsonEncode(await _call('heapSnapshot'))),
  );
  developer.registerExtension('ext.sj_deep_test.host', (method, args) async {
    final action = args['method'];
    if (!{
      'snapshot',
      'collect',
      'heapSnapshot',
      'closeRootAndSnapshot',
      'detachPlugins',
      'createEngine',
      'destroyEngine',
      'probe.childAction',
      'probe.udpUnattached',
    }.contains(action)) {
      return developer.ServiceExtensionResponse.error(-32602, 'method is not allowed');
    }
    final payload = <String, dynamic>{
      for (final entry in args.entries)
        if (entry.key != 'method') entry.key: entry.value,
    };
    final Object? value = action == 'destroyEngine' || action == 'probe.childAction' ? await _invoke(action!, payload) : await _call(action!, payload);
    return developer.ServiceExtensionResponse.result(jsonEncode(value));
  });
  final info = await developer.Service.getInfo();
  runner.event('ready', {'isolateId': developer.Service.getIsolateId(Isolate.current), 'serverUri': info.serverUri?.toString(), 'bootstrap': bootstrap});
  await runner.run();
}

@pragma('vm:entry-point')
void deepChildMain() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(_startChild());
}

Future<void> _startChild() async {
  final bootstrap = await _bootstrap();
  final id = bootstrap['engineId'] as String;
  // Observe the real native cache before SJBaseKit establishes its own stream.
  final initialNativeInBackground = await _initialPlatformEvent();
  final platformTransitions = <bool>[];
  final initialPlatformCallbacks = <bool>[];
  final initialPlatformReady = Completer<void>();
  var platformReady = false;
  var listeningToPlatform = true;
  void platformChanged() {
    if (!listeningToPlatform) return;
    final background = SJPlatformInfo.shared.inBackground;
    if (!platformReady) {
      initialPlatformCallbacks.add(background);
      if (background == initialNativeInBackground && !initialPlatformReady.isCompleted) initialPlatformReady.complete();
    } else {
      platformTransitions.add(background);
    }
    unawaited(
      _invoke('probe.childEvent', {
        'engineId': id,
        'type': platformReady ? 'platform' : 'platformInitialReplay',
        'inBackground': background,
      }),
    );
  }

  void removePlatformListener() {
    listeningToPlatform = false;
    SJPlatformInfo.shared.inBackgroundNotifier.removeListener(platformChanged);
  }

  Map<String, dynamic> platformSnapshot() => {
    'initialNativeInBackground': initialNativeInBackground,
    'inBackground': SJPlatformInfo.shared.inBackground,
    'initialCallbacks': initialPlatformCallbacks.toList(),
    'transitions': platformTransitions.toList(),
    'listening': listeningToPlatform,
  };

  SJPlatformInfo.shared.inBackgroundNotifier.addListener(platformChanged);
  SJBaseKit.initialize();
  if (SJPlatformInfo.shared.inBackground == initialNativeInBackground && !initialPlatformReady.isCompleted) initialPlatformReady.complete();
  await initialPlatformReady.future.timeout(const Duration(seconds: 10));
  platformReady = true;
  final subscription = SJNotificationPlugin.addListener((name, info) {
    unawaited(_invoke('probe.childEvent', {'engineId': id, 'type': 'notification', 'name': name, 'info': info}));
  });
  final cancelNetwork = SJNetworkPlugin.addNetworkStateListener((available, state) {
    unawaited(_invoke('probe.childEvent', {'engineId': id, 'type': 'network', 'available': available, 'state': state.value}));
  });
  _host.setMethodCallHandler((call) async {
    if (call.method != 'childAction') throw MissingPluginException(call.method);
    final args = Map<String, dynamic>.from(call.arguments as Map);
    switch (args['action']) {
      case 'cacheRead':
        return SJCacheManager.read(args['key'] as String);
      case 'platformSnapshot':
        return platformSnapshot();
      case 'udpStop':
        final rawTicket = args['ticket'];
        final ticket = rawTicket is num ? rawTicket.toInt() : int.tryParse('$rawTicket') ?? 0;
        return AirTransferPlugin.stopBroadcastReceiver(ticket);
      case 'removePlatformListener':
        removePlatformListener();
        return true;
      case 'removeListeners':
        subscription.cancel();
        cancelNetwork();
        removePlatformListener();
        return true;
      case 'pendingRequest':
        unawaited(
          SJNetworkPlugin.request(
            args['url'] as String,
            {},
            requestId: args['requestId'] as String,
          ).then<void>((_) {}, onError: (Object error, StackTrace stack) {}),
        );
        return true;
      default:
        throw MissingPluginException('${args['action']}');
    }
  });
  await _invoke('probe.childEvent', {'engineId': id, 'type': 'ready', 'platform': platformSnapshot()});
}
