import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:flutter/services.dart';
import 'package:sijia_base_kit/air_transfer/air_transfer_plugin.dart';
import 'package:sijia_base_kit/crash/crash_plugin.dart';
import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_base_kit/utils/task_runner/debounce.dart';
import 'package:sijia_base_kit/utils/task_runner/serial_queue.dart';

const host = MethodChannel('sj_ios_deep/host');
const worker = MethodChannel('sj_ios_deep/worker');
const cache = MethodChannel('com.sijia.flutter/CacheMethodChannel');
const platformEvents = EventChannel('com.sijia.flutter/PlatformInfoEventChannel');

Future<dynamic> native(String method, [Object? args]) => host.invokeMethod(method, args).timeout(const Duration(seconds: 10));

String canonical(Object? value) {
  Object? sort(Object? input) {
    if (input is Map) {
      final keys = input.keys.cast<String>().toList()..sort();
      return {for (final k in keys) k: sort(input[k])};
    }
    if (input is List) return input.map(sort).toList();
    return input;
  }

  return jsonEncode(sort(value));
}

bool same(Object? actual, Object? expected) => canonical(actual) == canonical(expected);
Future<void> waitUntil(FutureOr<bool> Function() test, {int seconds = 5}) async {
  final watch = Stopwatch()..start();
  while (!await test()) {
    if (watch.elapsed.inSeconds >= seconds) throw TimeoutException('condition after ${seconds}s');
    await Future<void>.delayed(const Duration(milliseconds: 35));
  }
}

@pragma('vm:entry-point')
void secondary() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cached = await platformEvents.receiveBroadcastStream().first.timeout(const Duration(seconds: 3));
  SJBaseKit.initialize();
  final shared = await SJCacheManager.read('ios-deep-shared');
  final ticket = await AirTransferPlugin.startBroadcastReceiver();
  SJNotification.addListener((name, info) {
    if (name == 'ios-deep-cross' || name == 'ios-deep-after-detach') {
      unawaited(worker.invokeMethod('received', {'name': name, 'value': info['value']}));
    }
  });
  final ticketIsolated = !await AirTransferPlugin.stopBroadcastReceiver((shared as Map)['ticket'] as int);
  await worker.invokeMethod('ready', {
    'shared': shared,
    'cached': cached['name'],
    'ticket': ticket.ticket,
    'started': ticket.started,
    'ticketIsolated': ticketIsolated,
  });
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text('sijia_base_kit iOS deep test'))),
    ),
  );
  unawaited(Runner().run());
}

class Runner with WidgetsBindingObserver {
  final checks = <Map<String, Object?>>[];
  final cases = <Map<String, Object?>>[];
  final states = <String>[];
  final lifecycle = <bool>[];
  final udp = <Map>[];
  String group = '';
  int get failed => checks.where((c) => c['passed'] == false).length;

  void emit(String event, Map<String, Object?> fields) => debugPrintSynchronously('[IOSDeep] ${jsonEncode({'event': event, ...fields})}');
  void check(String name, bool passed, [Object? details]) {
    final value = {'case': group, 'name': name, 'passed': passed, if (details != null) 'details': details.toString()};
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
    states.add(state.name);
    emit('lifecycle.flutter', {'state': state.name});
  }

  Future<void> run() async {
    WidgetsBinding.instance.addObserver(this);
    await test('startup', () async {
      check('real iOS platform', Platform.isIOS && PlatformOS.isIOS && !PlatformOS.isMacOS && !PlatformOS.isAndroid && !PlatformOS.isHarmonyOS);
      final events = <String>[];
      await platformEvents
          .receiveBroadcastStream()
          .firstWhere((event) {
            if (event is! Map || event['name'] is! String) return false;
            final name = event['name'] as String;
            events.add(name);
            return name == 'onEnterForeground';
          })
          .timeout(const Duration(seconds: 3));
      check(
        'native launch state reaches scene foreground in order',
        same(events, ['onEnterForeground']) || same(events, ['onEnterBackground', 'onEnterForeground']),
        events,
      );
    });
    var launchEvents = 0;
    final startupListener = SJNotification.addListener((name, info) {
      if (name == 'appDidFinishLaunching') launchEvents++;
    });
    SJBaseKit.initialize();
    SJBaseKit.initialize();
    await test('startup.notification', () async {
      try {
        await waitUntil(() => launchEvents != 0, seconds: 3);
        await Future<void>.delayed(const Duration(milliseconds: 200));
        check('cold start notification reaches Dart exactly once', launchEvents == 1, launchEvents);
      } finally {
        startupListener.cancel();
      }
    });
    SJPlatformInfo.shared.inBackgroundNotifier.addListener(() {
      lifecycle.add(SJPlatformInfo.shared.inBackground);
      emit('lifecycle.plugin', {'background': SJPlatformInfo.shared.inBackground});
    });

    await test('cache.values', () async {
      check('miss yields null', await SJCacheManager.read('ios-deep-missing') == null);
      final samples = <Object?>[
        '',
        '中文🙂',
        -3,
        7.5,
        true,
        false,
        ['a', 9, null],
        {
          'k': [
            1,
            {'a': 2},
          ],
        },
        Uint8List.fromList([1, 9, 255]),
      ];
      for (var i = 0; i < samples.length; i++) {
        final key = 'ios-deep-value-$i';
        final value = samples[i];
        await SJCacheManager.save(key, value);
        final actual = await SJCacheManager.read(key);
        check('round-trip value $i', same(actual, value) && (value is! Uint8List || actual is Uint8List), actual);
        await SJCacheManager.remove(key);
        check('remove value $i', await SJCacheManager.read(key) == null);
      }
      await SJCacheManager.save('ios-deep-overwrite', 'first');
      await SJCacheManager.save('ios-deep-overwrite', 'second');
      check('last write visible', await SJCacheManager.read('ios-deep-overwrite') == 'second');
      check('empty key rejects save', await cache.invokeMethod('memory_save', {'key': '', 'data': 7}) == false);
      check('missing key rejects remove', await cache.invokeMethod('memory_remove', {}) == false);
      check('missing data rejects save', await cache.invokeMethod('memory_save', {'key': 'ios-deep-no-data'}) == false);
      await SJCacheManager.remove('ios-deep-overwrite');
    });

    await test('cache.concurrent', () async {
      const count = 200;
      await Future.wait(List.generate(count, (i) => SJCacheManager.save('ios-deep-parallel-$i', {'index': i})));
      final values = await Future.wait(List.generate(count, (i) => SJCacheManager.read('ios-deep-parallel-$i')));
      check('200 concurrent entries mapped correctly', List.generate(count, (i) => values[i]['index'] == i).every((ok) => ok));
      await Future.wait(List.generate(count, (i) => SJCacheManager.remove('ios-deep-parallel-$i')));
      final empty = await Future.wait(List.generate(count, (i) => SJCacheManager.read('ios-deep-parallel-$i')));
      check('200 concurrent removals completed', empty.every((e) => e == null));
    });

    await test('paths.assets', () async {
      final temp = await SJFilePathPlugin.getTemporaryDirectory();
      final doc = await SJFilePathPlugin.getDocumentDirectory();
      final support = await SJFilePathPlugin.getApplicationSupportDirectory();
      check('cache directory exists', temp != null && await temp.exists(), temp);
      check('documents directory exists', doc != null && await doc.exists(), doc);
      check('support directory exists', support != null && await support.exists(), support);
      check('external storage yields null', await SJFilePathPlugin.getExternalStorageDirectory() == null);
      check('external storage list yields null', await SJFilePathPlugin.getExternalStorageDirectories() == null);
      check('external caches list yields null', await SJFilePathPlugin.getExternalCacheDirectories() == null);
      final actual = await SJFilePathPlugin.lookupPathForAsset('assets/images/good.png');
      final original = (await rootBundle.load('assets/images/good.png')).buffer.asUint8List();
      check('asset resolves to a readable file', actual.isNotEmpty && await File(actual).exists(), actual);
      if (actual.isNotEmpty && await File(actual).exists()) {
        check('asset bytes match Flutter rootBundle', same(await File(actual).readAsBytes(), original));
      }
      check('missing asset yields empty path', (await SJFilePathPlugin.lookupPathForAsset('assets/ios-deep-missing')).isEmpty);
      final emptyPath = await SJFilePathPlugin.lookupPathForAsset('');
      check('empty asset yields empty path', emptyPath.isEmpty, emptyPath);
      for (final directory in ['assets/images', 'assets/images/']) {
        check('asset directory yields empty path: $directory', (await SJFilePathPlugin.lookupPathForAsset(directory)).isEmpty);
      }
      if (support != null) {
        final fixture = File('${support.path}/ios-check-${SJUniqueKey.uuid()}.txt');
        try {
          await fixture.writeAsString('verify');
          check('support directory is writable', await fixture.readAsString() == 'verify');
          check('repeated Application Support lookup is stable', (await SJFilePathPlugin.getApplicationSupportDirectory())?.path == support.path);
        } finally {
          if (await fixture.exists()) await fixture.delete();
        }
      }
    });

    await test('storage.boundaries', () async {
      final storage = await SJFileStoragePlugin.getStorageDir();
      final temp = await SJFileStoragePlugin.getTempDir();
      check('native work directory exists', storage != null && await Directory(storage).exists(), storage);
      check('native temp directory exists', temp != null && await Directory(temp).exists(), temp);
      if (temp == null) return;
      final dir = Directory('$temp/ios-deep-${DateTime.now().microsecondsSinceEpoch}/nested');
      try {
        check('nested directory creation', await SJFileStoragePlugin.createDirAtPath(dir.path) && await dir.exists());
        check('existing directory succeeds', await SJFileStoragePlugin.createDirAtPath(dir.path));
        check('empty path rejected', !await SJFileStoragePlugin.createDirAtPath(''));
        final file = await File('${dir.path}/probe.txt').writeAsString('sijia 中文🙂', flush: true);
        check('Unicode file round-trip', await file.readAsString() == 'sijia 中文🙂');
        check('existing file rejected as directory', !await SJFileStoragePlugin.createDirAtPath(file.path));
        check('file parent rejected as directory', !await SJFileStoragePlugin.createDirAtPath('${file.path}/nested'));
      } finally {
        if (await dir.parent.exists()) await dir.parent.delete(recursive: true);
      }
    });

    await test('platform.user', () async {
      final info = await SJPlatformInfo.getPlatformInfo();
      final device = await SJPlatformInfo.getDeviceInfo();
      check('fixed platform channel', info['channel'] == 'iOS', info['channel']);
      final version = "${info['appVersionName']}+${info['appVersionCode']}";
      check('Flutter and bundle versions match', info['flutterVersion'] == version, info['flutterVersion']);
      for (final key in ['appBuildBranch', 'appBuildTime', 'appBuildUser', 'serverEnv']) {
        check('$key is a string', info[key] is String);
      }
      check('Apple identity from native delegate', info['deviceBrand'] == 'Apple' && device['deviceBrand'] == 'Apple', device);
      check('system version consistent', info['systemVersion'] is String && info['systemVersion'] == device['systemVersion'], info['systemVersion']);
      check('app bundle matches configured example ID', info['appId'] == 'com.example.sijiaBaseKitExample', info['appId']);
      check('session and device identifiers present', [info['sessionId'], info['deviceId']].every((e) => e is String && e.isNotEmpty));
      final before = await SJPlatformInfo.getUserInfo();
      try {
        final item = <String, dynamic>{
          'id': 874,
          'nickname': '测试',
          'metadata': {
            'sample': [1, false],
          },
        };
        check('user update accepted', await SJPlatformInfo.updateUserInfo(item));
        check('user map round-trip', same(await SJPlatformInfo.getUserInfo(), item));
        check('second user replaces first', await SJPlatformInfo.updateUserInfo({'id': 875}) && same(await SJPlatformInfo.getUserInfo(), {'id': 875}));
      } finally {
        await SJPlatformInfo.updateUserInfo(Map<String, dynamic>.from(before));
      }
    });

    await test('log.crash', () async {
      SJLog.d('ios-deep-debug', {'level': 0}, tag: 'IOSDeep');
      SJLog.i('ios-deep-info', {'level': 1}, tag: 'IOSDeep');
      SJLog.e('ios-deep-error', {'level': 2}, tag: 'IOSDeep');
      SJLog.ut('ios-deep-analytics', {'payload': '中文'}, config: {'debug': true});
      SJCrashPlugin.post(FlutterErrorDetails(exception: StateError('ios-deep-crash-direct'), stack: StackTrace.current));
      SJCrashCollector.post(() => throw StateError('ios-deep-crash-guarded'));
      await waitUntil(() async => (await native('snapshot'))['crashes'].length >= 2);
      final Map p = await native('snapshot');
      check('native log levels 0,1,2', same((p['logs'] as List).map((e) => e['level']).toList(), [0, 1, 2]), p['logs']);
      check('native log structured payload', (p['logs'][0]['extra'] as String).contains('"level"'));
      check(
        'analytics payload and config reach delegate',
        same(p['analytics'], [
          {
            'event': 'ios-deep-analytics',
            'extra': {'payload': '中文'},
            'config': {'debug': true},
          },
        ]),
        p['analytics'],
      );
      check(
        'direct and guarded crashes report with stacks',
        (p['crashes'] as List).length == 2 && (p['crashes'] as List).every((e) => (e['stack'] as String).isNotEmpty),
        p['crashes'],
      );
    });

    await test('notification.listeners', () async {
      final first = <Map>[];
      final second = <Map>[];
      final a = SJNotification.addListener((n, p) {
        if (n.startsWith('ios-deep-notice')) first.add(p);
      });
      final b = SJNotification.addListener((n, p) {
        if (n.startsWith('ios-deep-notice')) second.add(p);
      });
      try {
        await SJNotification.sendNotification('ios-deep-notice-dart', {
          'token': '中文',
          'array': [1, false],
        });
        await native('notice', {
          'name': 'ios-deep-notice-native',
          'info': {'native': true},
        });
        await waitUntil(() => first.length >= 2 && second.length >= 2);
        check(
          'Dart and iOS broadcasts preserve payload across both listeners',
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
        await SJNotification.sendNotification('ios-deep-notice-cancel', null);
        await waitUntil(() => second.length >= 3);
        check('removed listener stops receiving', first.length == 2 && second.last.isEmpty);
      } finally {
        a.cancel();
        b.cancel();
      }
    });

    await test('network.events', () async {
      final current = await SJNetwork.networkState();
      check('reachability availability agrees with current state', await SJNetwork.isAvailable() == (current != SJNetworkState.disconnect), current.name);
      check('traffic snapshot API returns its iOS value', await SJNetwork.getTrafficSnapshot() == null);
      final changes = <String>[];
      final removable = SJNetwork.addNetworkStateListener((available, state) => changes.add('${state.name}:$available'));
      try {
        await native('network.state', 0);
        await native('network.state', 2);
        await native('network.state', 2);
        await native('network.state', 3);
        await waitUntil(() => changes.length >= 3);
        check('disconnect, wifi, cellular events observed with deduplication', same(changes, ['disconnect:false', 'wifi:true', 'cellular:true']), changes);
        removable();
        await native('network.state', 0);
        await Future<void>.delayed(const Duration(milliseconds: 120));
        check('network removal stops callbacks', changes.length == 3);
      } finally {
        removable();
      }
    });

    await test('network.http', () async {
      final sample = await SJNetwork.request('/ios-deep-default', null);
      check('stock iOS delegate returns sample error abc', sample.error == 'abc' && sample.code == 0, sample.error);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final arrived = <String>[];
      server.listen((request) async {
        arrived.add(request.uri.path);
        try {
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
        } catch (_) {}
      });
      final base = 'http://127.0.0.1:${server.port}';
      try {
        check('native URLSession test delegate installed', await native('network.install') == true);
        final body = {'ok': true, 'text': '中文'};
        for (final method in SJRequestMethod.values) {
          final response = await SJNetwork.request(
            '$base/echo?query=abc',
            method == SJRequestMethod.get ? null : body,
            method: method,
            headers: {'X-Deep': 'ios'},
            config: {'case': method.value},
          );
          check(
            '${method.value} reaches loopback server and round-trips',
            response.code == 200 &&
                response.error.isEmpty &&
                same(response.data, {
                  'method': method.value,
                  'query': {'query': 'abc'},
                  'header': 'ios',
                  'body': method == SJRequestMethod.get ? null : body,
                }),
            response.data,
          );
        }
        final status = await SJNetwork.request('$base/status', null);
        check('HTTP 503 error mapping', status.code == 503 && status.error == 'http', status.error);
        final invalid = await SJNetwork.request('$base/invalid', null);
        check('invalid JSON error mapping', invalid.code == 200 && invalid.error == 'invalid-json', invalid.error);
        final request = SJNetworkRequest('$base/delay', config: {'case': 'cancel'});
        final future = request.request();
        await waitUntil(() => arrived.contains('/delay'));
        await SJNetwork.cancelRequestId(request.requestId);
        final result = await future;
        final Map p = await native('snapshot');
        check('native transport cancels an in-flight request', result.error == 'cancelled', result.error);
        check(
          'cancel matches namespaced request ID',
          p['cancels'].last == p['requests'].last['id'] && (p['cancels'].last as String).endsWith('_${request.requestId}'),
          p['cancels'],
        );
        check('request config arrives at native delegate', same(p['requests'].last['config'], {'case': 'cancel'}));
        check('no leaked native HTTP tasks', p['pending'] == 0);
      } finally {
        await server.close(force: true);
      }
      final dead = await SJNetwork.request('$base/unavailable', null);
      check('closed transport maps connection error', dead.error == 'transport', dead.error);
    });

    await test('air_transfer.udp', () async {
      final listener = SJNotification.addListener((n, p) {
        if (n == 'AirTransferServer') udp.add(p);
      });
      final tickets = <int>[];
      int? fd;
      try {
        final concurrent = await Future.wait(List.generate(2, (_) => AirTransferPlugin.startBroadcastReceiver()));
        tickets.addAll(concurrent.map((t) => t.ticket));
        check(
          'concurrent start gives two bound distinct tickets',
          concurrent.every((t) => t.started && t.ticket > 0) && tickets.toSet().length == 2,
          concurrent.map((t) => [t.ticket, t.started]).toList(),
        );
        if (concurrent.any((t) => !t.started)) return;
        fd = await native('udp.open') as int;
        Future<bool> send(String text) async {
          final Map outcome = await native('udp.send', {'fd': fd, 'message': text});
          if (outcome['sent'] != outcome['expected']) throw StateError('native sendto: $outcome');
          return true;
        }

        await send('{broken}');
        await send(jsonEncode({'name': 'wrong', 'token': 'bad-name'}));
        final Map oversized = await native('udp.send', {
          'fd': fd,
          'message': jsonEncode({'name': 'AirTransferServer', 'token': 'big', 'value': 'x' * 20500}),
        });
        emit('udp.oversize', {'outcome': oversized.toString(), 'simulatorSent': oversized['sent'] == oversized['expected']});
        await send('{"name":"AirTransferServer","token":"deep","layers":${'[' * 35}0${']' * 35}}');
        await send(jsonEncode({'name': 'AirTransferServer', 'token': 'valid-1', 'value': '中文'}));
        await waitUntil(() => udp.any((p) => p['token'] == 'valid-1'));
        await Future<void>.delayed(const Duration(milliseconds: 160));
        check(
          'valid packet arrives with Unicode and malformed packets are filtered',
          udp.length == 1 && udp.single['value'] == '中文',
          udp.map((p) => p['token']).toList(),
        );
        check('same-source follow-up datagram sent', await send(jsonEncode({'name': 'AirTransferServer', 'token': 'same-source'})));
        await Future<void>.delayed(const Duration(milliseconds: 450));
        check('same peer delivers more than one valid message', udp.any((p) => p['token'] == 'same-source'), udp.map((p) => p['token']).toList());
        check('unknown ticket cannot stop receiver', !await AirTransferPlugin.stopBroadcastReceiver(0));
        check(
          'first ticket stops, duplicate stop rejected',
          await AirTransferPlugin.stopBroadcastReceiver(tickets.first) && !await AirTransferPlugin.stopBroadcastReceiver(tickets.first),
        );
        check('data submitted from original peer after first ticket stops', await send(jsonEncode({'name': 'AirTransferServer', 'token': 'valid-2-same'})));
        await Future<void>.delayed(const Duration(milliseconds: 450));
        check('data from established peer reaches remaining subscription', udp.any((p) => p['token'] == 'valid-2-same'), udp.map((p) => p['token']).toList());
        final next = await native('udp.open') as int;
        await native('udp.close', fd);
        fd = next;
        check('data submitted from new peer after first ticket stops', await send(jsonEncode({'name': 'AirTransferServer', 'token': 'valid-2-new'})));
        await Future<void>.delayed(const Duration(milliseconds: 450));
        check('remaining ticket keeps listening for packets from new peer', udp.any((p) => p['token'] == 'valid-2-new'), udp.map((p) => p['token']).toList());
        check('last ticket stops receiver', await AirTransferPlugin.stopBroadcastReceiver(tickets.last));
        await Future<void>.delayed(const Duration(milliseconds: 400));
        await send(jsonEncode({'name': 'AirTransferServer', 'token': 'stopped'}));
        await Future<void>.delayed(const Duration(milliseconds: 200));
        check('no packets after final stop', !udp.any((p) => p['token'] == 'stopped'));
      } finally {
        if (fd != null) await native('udp.close', fd);
        listener.cancel();
        for (final t in tickets) {
          await AirTransferPlugin.stopBroadcastReceiver(t);
        }
      }
    });

    await test('air_transfer.receive_size', () async {
      final received = <String>[];
      final listener = SJNotification.addListener((name, payload) {
        if (name == 'AirTransferServer' && payload['token'] is String) received.add(payload['token'] as String);
      });
      String payload(String token, int size) {
        final base = jsonEncode({'name': 'AirTransferServer', 'token': token, 'value': ''});
        return jsonEncode({'name': 'AirTransferServer', 'token': token, 'value': 'x' * (size - base.length)});
      }

      try {
        final allowed = await native('udp.injectReceivedData', payload('at-limit', 20480));
        final rejected = await native('udp.injectReceivedData', payload('over-limit', 20481));
        check('fixtures reach native handler with exact datagram sizes', allowed == 20480 && rejected == 20481);
        await waitUntil(() => received.contains('at-limit'));
        await Future<void>.delayed(const Duration(milliseconds: 200));
        check('accepts a 20,480-byte packet at the receiver boundary', received.contains('at-limit'), received);
        check('drops a 20,481-byte packet at the receiver boundary', !received.contains('over-limit'), received);
      } finally {
        listener.cancel();
      }
    });

    await test('engines.broadcast', () async {
      final first = await AirTransferPlugin.startBroadcastReceiver();
      final received = <String>[];
      final notice = SJNotification.addListener((n, p) {
        if (n.startsWith('ios-deep-cross') || n == 'ios-deep-after-detach') received.add(n);
      });
      final socket = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
      final packets = <Map>[];
      final udpNotice = SJNotification.addListener((n, p) {
        if (n == 'AirTransferServer') packets.add(p);
      });
      try {
        await SJCacheManager.save('ios-deep-shared', {'token': 'cross-engine', 'ticket': first.ticket});
        check('secondary Flutter engine started', await native('engine.spawn') == true);
        await waitUntil(() async => (await native('engine.state'))['shared'] != null, seconds: 8);
        final Map state = await native('engine.state');
        check('second engine sees native shared cache', same(state['shared'], {'token': 'cross-engine', 'ticket': first.ticket}));
        check('second engine gets cached foreground', state['cached'] == 'onEnterForeground', state['cached']);
        check(
          'second engine binds UDP and cannot stop primary ticket',
          state['started'] == true && state['ticket'] != first.ticket && state['ticketIsolated'] == true,
          state,
        );
        check('primary cannot stop secondary UDP ticket', !await AirTransferPlugin.stopBroadcastReceiver(state['ticket'] as int));
        await SJNotification.sendNotification('ios-deep-cross', {'value': 'test'});
        await waitUntil(() async => (await native('engine.state'))['received'] != null && received.isNotEmpty);
        check(
          'one Flutter broadcast reaches both engines',
          received.single == 'ios-deep-cross' && same((await native('engine.state'))['received'], {'name': 'ios-deep-cross', 'value': 'test'}),
        );
        check('secondary native engine detaches', await native('engine.detach') == true);
        await SJNotification.sendNotification('ios-deep-after-detach', {});
        await waitUntil(() => received.length == 2);
        check('primary remains live after detach', (await native('engine.state'))['received']['name'] == 'ios-deep-cross');
        socket.send(utf8.encode(jsonEncode({'name': 'AirTransferServer', 'token': 'primary-after-detach'})), InternetAddress.loopbackIPv4, 9696);
        await waitUntil(() => packets.any((p) => p['token'] == 'primary-after-detach'));
        check('secondary teardown preserves primary UDP', packets.length == 1);
        check('primary stops its own ticket after detach', await AirTransferPlugin.stopBroadcastReceiver(first.ticket));
      } finally {
        await native('engine.detach');
        await AirTransferPlugin.stopBroadcastReceiver(first.ticket);
        await SJCacheManager.remove('ios-deep-shared');
        socket.close();
        notice.cancel();
        udpNotice.cancel();
      }
    });

    await test('dart.utilities', () async {
      final keys = List.generate(500, (_) => SJUniqueKey.uuid());
      check('500 UUIDs distinct', keys.toSet().length == 500);
      final data = <String, dynamic>{
        'nested': {
          'items': ['first', 'second'],
        },
        'bool': 1,
        'int': '42',
      };
      final copy = SJMapParser.copy(data);
      data.setPathValue('nested.items.[0]', 'changed');
      check(
        'map deep copy independent of path mutation',
        copy.getPathValue<String>('nested.items.[0]') == 'first' && data.getPathValue<String>('nested.items.[0]') == 'changed',
      );
      check(
        'map/string parser positive and invalid cases',
        data.getInt('int') == 42 && data.getBool('bool') == true && 'bad'.toInt() == null && '1.25'.toDouble() == 1.25,
      );
      check('list parser missing index and predicate', ['a', 'b'].getOrNull(9) == null && ['a', 'b'].findOrNull((e) => e == 'b') == 'b');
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
      check('15 callers share one run-once result', calls == 1 && results.every((e) => e == 0));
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
      check('15 callbacks execute in queue order', same(order, List.generate(15, (i) => i)) && queue.isIdle);
      final debounce = SJDebounce(delay: const Duration(milliseconds: 20));
      final executed = <int>[];
      for (var i = 0; i < 20; i++) {
        debounce.schedule(() => executed.add(i));
      }
      await waitUntil(() => executed.isNotEmpty);
      check('20 debounce events execute final callback only', same(executed, [19]));
      final model = SJDataModel<int>(0);
      final changes = <int>[];
      final cancel = model.addListenerV2(() => changes.add(model.value));
      model.update(1);
      model.reset();
      cancel();
      model.update(2);
      model.dispose();
      check('ViewModel update/reset and removal', same(changes, [1, 0]), changes);
    });

    await test('notifications.pressure', () async {
      var removedCalls = 0;
      var keptCalls = 0;
      final keep = SJNotification.addListener((n, p) {
        if (n == 'ios-deep-pressure') keptCalls++;
      });
      try {
        for (var i = 0; i < 300; i++) {
          final local = SJNotification.addListener((n, p) {
            if (n == 'ios-deep-pressure') removedCalls++;
          });
          local.cancel();
        }
        for (var i = 0; i < 40; i++) {
          await SJNotification.sendNotification('ios-deep-pressure', {'i': i});
        }
        await waitUntil(() => keptCalls >= 40);
        check('40 messages delivered once after 300 add/remove cycles', keptCalls == 40 && removedCalls == 0, [keptCalls, removedCalls]);
      } finally {
        keep.cancel();
      }
    });

    await test('platform.lifecycle', () async {
      check('plugin reports foreground before transition', SJPlatformInfo.shared.isForeground);
      emit('lifecycle.request', {'action': 'switch away then reactivate'});
      final doc = await SJFilePathPlugin.getDocumentDirectory();
      await File('${doc!.path}/ios-deep-ready').writeAsString('switch away and return', flush: true);
      await waitUntil(() => lifecycle.contains(true) && lifecycle.last == false, seconds: 120);
      check('native background-to-foreground sequence', same(lifecycle, [true, false]), lifecycle);
      await Future<void>.delayed(const Duration(seconds: 3));
      check('Flutter observed paused and resumed', states.contains('paused') && states.last == 'resumed', states);
    });
    final report = <String, Object?>{
      'platform': Platform.operatingSystem,
      'runtime': Platform.operatingSystemVersion,
      'passed': checks.length - failed,
      'failed': failed,
      'cases': cases,
      'checks': checks,
      'lifecycle': states,
    };
    final doc = await SJFilePathPlugin.getDocumentDirectory();
    await File('${doc!.path}/ios-deep-report.json').writeAsString(const JsonEncoder.withIndent('  ').convert(report), flush: true);
    emit('run.finished', {'passed': report['passed'], 'failed': failed, 'cases': cases.length});
  }
}
