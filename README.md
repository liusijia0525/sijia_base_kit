# sijia_base_kit

Flutter 基础能力插件，支持 Android、iOS、macOS 和 HarmonyOS。

当前包设置了 `publish_to: none`，不会发布到 pub.dev，通过 Git 依赖使用。

## 安装

```yaml
dependencies:
  sijia_base_kit:
    git:
      url: https://github.com/liusijia0525/sijia_base_kit.git
      ref: 1.0.0
```

应用启动时初始化一次：

```dart
import 'package:sijia_base_kit/sijia_base_kit.dart';

void main() {
  SJBaseKit.initialize();
  runApp(const MyApp());
}
```

## 包含的能力

- 日志 `SJLog`、崩溃收集 `SJCrashCollector`、缓存 `SJCacheManager`
- 网络 `SJNetwork`、通知 `SJNotification`、平台信息 `SJPlatformInfo`
- 文件路径 `SJFilePathPlugin`、文件存储 `SJFileStoragePlugin`
- 以及其他工具

示例工程在 `example/`。

## 开发

```shell
flutter pub get
cd example && flutter pub get
```

## 注意

HarmonyOS 签名只保留在本机。`example/ohos/Certificate/` 以及 `example/ohos/build-profile.json5` 里的 keystore、证书和密码不要提交。

## 许可证

[MIT](LICENSE)
