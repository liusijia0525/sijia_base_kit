# Android 深度测试

启动 Android 模拟器并用 `adb devices` 获取模拟器序列号。构建需要配置好 Android SDK 的 Flutter 环境和 JDK 17。运行脚本需要 Python 3 和 PATH 中的 `adb`。

从仓库根目录运行以下命令。

```shell
cd example
flutter build apk --debug --target test/android_deep_test.dart
python3 tool/android_deep_test.py emulator-5554 build/android-deep-test
```

替换示例中的模拟器序列号。每次运行使用新的输出目录，脚本会将 APK 安装到指定模拟器，执行前后台切换，触发 Dart GC，并保存断言报告与日志。断言失败或测试中断时返回非零退出码。测试期间使用本机环回端口 18765。

这个 APK 使用 `test/android_deep_test.dart` 作为 Dart 入口。普通示例通过默认的 `lib/main.dart` 启动，可在 `example` 目录执行 `flutter run -d emulator-5554`。
