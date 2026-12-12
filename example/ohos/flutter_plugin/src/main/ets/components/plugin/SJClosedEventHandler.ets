import {
  FlutterPluginBinding,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
} from '@ohos/flutter_ohos'

/**
 * EventChannel 关闭后的取消订阅应答器。
 * Dart 收到流结束信号后会发送 cancel，解绑期间仍需确认这次请求。
 * 共享实例只处理协议，不保存插件、引擎、绑定或 EventSink。
 */
export class SJClosedEventHandler implements MethodCallHandler {
  private static readonly shared: SJClosedEventHandler = new SJClosedEventHandler()

  private constructor() {
  }

  /**
   * 在卸载旧 StreamHandler 后、发送 endOfStream 前安装。
   * 新绑定会覆盖此处理器，避免延迟注销任务误删新通道。
   */
  static install(binding: FlutterPluginBinding, channelName: string): void {
    new MethodChannel(binding.getBinaryMessenger(), channelName)
      .setMethodCallHandler(SJClosedEventHandler.shared)
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'cancel') {
      result.success(null)
    } else {
      result.notImplemented()
    }
  }
}
