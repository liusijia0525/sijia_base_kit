import 'dart:async';
import 'dart:io';
import 'package:sijia_base_kit/crash/crash_plugin.dart';
import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_base_kit/utils/task_runner/debounce.dart';
import 'package:sijia_base_kit/utils/task_runner/serial_queue.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SJBaseKit.initialize();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static const String tag = 'sijia_base_kit_main';

  @override
  void initState() {
    super.initState();
    test();
  }

  Future<void> test() async {
    // 异常捕获
    SJCrashPlugin.post(
      FlutterErrorDetails(
        exception: Exception('test exception'),
        stack: StackTrace.current,
      ),
    );

    // 日志
    SJLog.d('Debug', {'a': 1, 'b': '2'}, tag: tag, tag1: 'SJLog', tag2: '2', tag3: '3');
    SJLog.i('Info', {'c': 3, 'd': '4'}, tag: tag, tag1: 'SJLog', tag2: '2');
    SJLog.e('Error', {'e': 5, 'f': '6'}, tag: tag, tag1: 'SJLog');

    // 埋点
    SJLog.ut('ut_event', {'g': 7, 'h': '8'});

    // 内存缓存
    await SJCacheManager.save('key1', 'value11');
    String? value1 = await SJCacheManager.read('key1');
    SJLog.d('value1: $value1', null, tag: tag, tag1: 'SJCacheManager');
    await SJCacheManager.remove('key1');
    String? value2 = await SJCacheManager.read('key1');
    SJLog.e('value2: $value2', null, tag: tag, tag1: 'SJCacheManager');

    // 文件路径
    Directory? temporaryDirectory = await SJFilePathPlugin.getTemporaryDirectory();
    SJLog.d('temporaryDirectory=$temporaryDirectory', null, tag: tag, tag1: 'SJFilePathPlugin');
    Directory? documentDirectory = await SJFilePathPlugin.getDocumentDirectory();
    SJLog.d('documentDirectory=$documentDirectory', null, tag: tag, tag1: 'SJFilePathPlugin');
    Directory? supportDirectory = await SJFilePathPlugin.getApplicationSupportDirectory();
    SJLog.d('supportDirectory=$supportDirectory', null, tag: tag, tag1: 'SJFilePathPlugin');
    Directory? externalStorageDirectory = await SJFilePathPlugin.getExternalStorageDirectory();
    SJLog.d('externalStorageDirectory=$externalStorageDirectory', null, tag: tag, tag1: 'SJFilePathPlugin');
    List<Directory>? externalStorageDirectories = await SJFilePathPlugin.getExternalStorageDirectories();
    if (externalStorageDirectories == null) {
      SJLog.d('externalStorageDirectories is null', null, tag: tag, tag1: 'SJFilePathPlugin');
    } else if (externalStorageDirectories.isEmpty) {
      SJLog.d('externalStorageDirectories is empty', null, tag: tag, tag1: 'SJFilePathPlugin');
    } else {
      for (Directory directory in externalStorageDirectories) {
        SJLog.d('externalStorageDirectories=${directory.path}', null, tag: tag, tag1: 'SJFilePathPlugin');
      }
    }
    List<Directory>? externalCacheDirectories = await SJFilePathPlugin.getExternalCacheDirectories();
    if (externalCacheDirectories == null) {
      SJLog.d('externalCacheDirectories is null', null, tag: tag, tag1: 'SJFilePathPlugin');
    } else if (externalCacheDirectories.isEmpty) {
      SJLog.d('externalCacheDirectories is empty', null, tag: tag, tag1: 'SJFilePathPlugin');
    } else {
      for (Directory directory in externalCacheDirectories) {
        SJLog.d('externalCacheDirectories=${directory.path}', null, tag: tag, tag1: 'SJFilePathPlugin');
      }
    }
    final String assetPath = await SJFilePathPlugin.lookupPathForAsset('assets/missing.txt');
    SJLog.d('lookupPathForAsset missing.txt=$assetPath', null, tag: tag, tag1: 'SJFilePathPlugin');
    final String goodPath = await SJFilePathPlugin.lookupPathForAsset('assets/images/good.png');
    SJLog.d('lookupPathForAsset good.png=$goodPath', null, tag: tag, tag1: 'SJFilePathPlugin');

    // 文件存储
    final String? storageDir = await SJFileStoragePlugin.getStorageDir();
    SJLog.d('storageDir=$storageDir', null, tag: tag, tag1: 'SJFileStorage');
    final String? tempDir = await SJFileStoragePlugin.getTempDir();
    SJLog.d('tempDir=$tempDir', null, tag: tag, tag1: 'SJFileStorage');
    if (tempDir != null) {
      final bool created = await SJFileStoragePlugin.createDirAtPath('$tempDir/demo');
      SJLog.d('createDirAtPath=$created', null, tag: tag, tag1: 'SJFileStorage');

      /// 目录创建之后，在 demo 里写入 hello.txt，再读回来确认文件和内容都在。
      final File demoFile = File('$tempDir/demo/hello.txt');
      await demoFile.writeAsString('sijia', flush: true);
      final bool fileExists = await demoFile.exists();
      final String fileContent = fileExists ? await demoFile.readAsString() : '';
      SJLog.d(
        'demoFile exists=$fileExists, content=$fileContent, path=${demoFile.path}',
        null,
        tag: tag,
        tag1: 'SJFileStorage',
      );
    }

    // 网络事件
    SJNetworkPlugin.addNetworkStateListener((isAvailable, networkState) {
      SJLog.d('OnNetworkChanged', {'isAvailable': isAvailable, 'networkState': networkState.value}, tag: tag);
    });
    bool isAvailable = await SJNetworkPlugin.isAvailable();
    SJLog.d('isAvailable=$isAvailable', null, tag: tag, tag1: 'SJNetworkPlugin');
    SJNetworkState networkState = await SJNetworkPlugin.getNetworkState();
    SJLog.d('networkState=${networkState.name}', null, tag: tag, tag1: 'SJNetworkPlugin');
    final Map<String, dynamic> arguments = <String, dynamic>{};
    arguments['limit'] = -1;
    arguments['offset'] = -1;
    SJNetworkResponse responseV1 = await SJNetworkPlugin.request(
      '/bapi/alivia/shop/list-flex-ng',
      arguments,
      method: SJRequestMethod.post,
      headers: {'bcd': 456},
      config: {'abc': '123'},
    );
    SJLog.d('responseV1.error=${responseV1.error}', null, tag: tag, tag1: 'SJNetworkPlugin', tag2: 'apiV1');
    SJLog.d('responseV1.code=${responseV1.code}', null, tag: tag, tag1: 'SJNetworkPlugin', tag2: 'apiV1');
    SJLog.d('responseV1.data=${responseV1.data}', null, tag: tag, tag1: 'SJNetworkPlugin', tag2: 'apiV1');
    SJNetworkRequest api = SJNetworkRequest(
      '/bapi/alivia/shop/list-flex-ng',
      body: arguments,
      method: SJRequestMethod.post,
      config: {'abc': '123'},
    );
    api.request().then((SJNetworkResponse responseV2) {
      SJLog.d('responseV2.error=${responseV2.error}', null, tag: tag, tag1: 'SJNetworkPlugin', tag2: 'apiV2');
      SJLog.d('responseV2.code=${responseV2.code}', null, tag: tag, tag1: 'SJNetworkPlugin', tag2: 'apiV2');
      SJLog.d('responseV2.data=${responseV2.data}', null, tag: tag, tag1: 'SJNetworkPlugin', tag2: 'apiV2');
    });
    api.cancel();
    final SJTrafficInfo? traffic = await SJNetwork.getTrafficSnapshot();
    SJLog.d(
      'traffic uploaded=${traffic?.uploadedText}, downloaded=${traffic?.downloadedText}',
      null,
      tag: tag,
      tag1: 'SJNetwork',
    );

    /// 通知
    final SJNotificationListener notificationListener = SJNotificationPlugin.addListener((key, info) {
      SJLog.d('receive event, key: $key', info, tag: tag, tag1: 'SJNotificationPlugin');
    });
    Future<void>.delayed(const Duration(seconds: 30)).then((value) => notificationListener.cancel());
    SJNotificationPlugin.sendNotification('Flutter通知', {'a1': 'b2'});

    /// 平台信息
    final platformInfo = await SJPlatformInfo.getPlatformInfo();
    SJLog.d('SJPlatformInfoPlugin:: platformInfo:', platformInfo, tag: tag);
    final deviceInfo = await SJPlatformInfo.getDeviceInfo();
    SJLog.d('SJPlatformInfoPlugin:: deviceInfo:', deviceInfo, tag: tag);
    final userInfo = await SJPlatformInfo.getUserInfo();
    SJLog.d('SJPlatformInfoPlugin:: userInfo:', userInfo, tag: tag);
    final updated = await SJPlatformInfo.updateUserInfo({'userId': 789, 'userName': 'ccc'});
    SJLog.d('SJPlatformInfoPlugin:: updateUserInfo=$updated', null, tag: tag);
    final userInfoAfterUpdate = await SJPlatformInfo.getUserInfo();
    SJLog.d('SJPlatformInfoPlugin:: userInfo after update:', userInfoAfterUpdate, tag: tag);
    SJLog.d(
      'android=${PlatformOS.isAndroid}, ios=${PlatformOS.isIOS}, macos=${PlatformOS.isMacOS}, ohos=${PlatformOS.isHarmonyOS}',
      null,
      tag: tag,
      tag1: 'PlatformOS',
    );

    /// 平台前后台状态
    SJPlatformInfo.shared.inBackgroundNotifier.addListener(() {
      SJLog.d('SJPlatformInfoPlugin::inBackground=${SJPlatformInfo.shared.inBackground}', null, tag: tag);
    });

    /// 唯一标识
    SJLog.d('key=${SJUniqueKey.key()}', null, tag: tag, tag1: 'SJUniqueKey');
    SJLog.d('uuid=${SJUniqueKey.uuid()}', null, tag: tag, tag1: 'SJUniqueKey');

    /// 数据解析
    final Map<String, dynamic> source = <String, dynamic>{
      'name': 'sijia',
      'count': '3',
      'ok': 1,
      'extra': '{"a":1}',
      'user': <String, dynamic>{
        'tags': <String>['a', 'b'],
      },
    };
    final Map<String, dynamic> copied = SJMapParser.copy(source);
    (copied['user'] as Map)['tags'] = <String>['changed'];
    source.setPathValue('user.tags.[0]', 'z');
    SJLog.d('source=${source.getString('name')}, copy=${copied.getString('name')}', null, tag: tag, tag1: 'SJMapParser');
    SJLog.d(
      'path=${source.getPathValue<String>('user.tags.[0]')}, count=${source.getInt('count')}, bool=${source.getBool('ok')}',
      null,
      tag: tag,
      tag1: 'SJMapParser',
    );
    SJLog.d('map=${source.getMap('extra')}, copyTags=${(copied['user'] as Map)['tags']}', null, tag: tag, tag1: 'SJMapDeepCopy');
    SJLog.d('int=${'12'.toInt()}, double=${'1.5'.toDouble()}, bool=${'yes'.toBool()}', null, tag: tag, tag1: 'SJStringParser');
    SJLog.d('map=${'{x1: 0.0; x2: #FFFFFF}'.toMap()}', null, tag: tag, tag1: 'SJStringParser');
    final List<String> names = <String>['a', 'b', 'c'];
    SJLog.d(
      'get=${names.getOrNull(1)}, missing=${names.getOrNull(9)}, find=${names.findOrNull((String item) => item == 'c')}',
      null,
      tag: tag,
      tag1: 'SJListParser',
    );

    /// 任务执行
    int onceCalls = 0;
    final SJRunOnce once = SJRunOnce();
    final int onceFirst = await once.run(() {
      onceCalls++;
      return 1;
    });
    final int onceSecond = await once.run(() {
      onceCalls++;
      return 2;
    });
    SJLog.d('first=$onceFirst, second=$onceSecond, calls=$onceCalls', null, tag: tag, tag1: 'SJRunOnce');

    int debounceCount = 0;
    final Completer<void> debounceDone = Completer<void>();
    final SJDebounce debounce = SJDebounce(delay: const Duration(milliseconds: 50));
    debounce.schedule(() {
      debounceCount++;
    });
    debounce.schedule(() {
      debounceCount++;
      if (!debounceDone.isCompleted) {
        debounceDone.complete();
      }
    });
    await debounceDone.future;
    SJLog.d('count=$debounceCount', null, tag: tag, tag1: 'SJDebounce');

    final List<int> order = <int>[];
    final SJSerialQueue queue = SJSerialQueue();
    queue.add(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      order.add(1);
    });
    await queue.add(() async {
      order.add(2);
    });
    SJLog.d('order=$order, idle=${queue.isIdle}', null, tag: tag, tag1: 'SJSerialQueue');

    /// ViewModel
    final SJDataModel<int> dataModel = SJDataModel<int>(0);
    final VoidCallback removeDataListener = dataModel.addListenerV2(() {
      SJLog.d('value=${dataModel.value}', null, tag: tag, tag1: 'SJDataModel');
    });
    dataModel.update(2);
    dataModel.reset();
    dataModel.removeListenerV2(removeDataListener);
    dataModel.dispose();

    ///
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('sijia_base_kit'),
        ),
        body: const Center(
          child: Text('Running on: 1'),
        ),
      ),
    );
  }
}
