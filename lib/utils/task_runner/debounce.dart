import 'dart:async';

/// 防抖：每次调度取消上一次，只执行最后一次。
class SJDebounce {
  SJDebounce({this.delay = const Duration(seconds: 1)});

  /// 延迟时间
  final Duration delay;

  /// 定时器
  Timer? _timer;

  /// 是否已取消或未调度
  bool get isCancelled => _timer == null || !_timer!.isActive;

  /// 在 [delay] 后执行 [callback]，若此前有未执行的任务会先取消。
  void schedule(void Function() callback) {
    cancel();
    _timer = Timer(delay, () {
      cancel();
      callback();
    });
  }

  /// 取消本次延迟任务，若尚未执行则不会再执行。
  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
