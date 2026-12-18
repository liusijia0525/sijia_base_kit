import 'dart:async';
import 'dart:collection';

/// 串行队列：任务按入队顺序依次执行，前一个完成后才执行下一个。
/// - 单个任务异常不会中断后续任务
/// - [clear] 丢弃尚未开始的任务；正在执行的任务不受影响
/// - 被 [clear] 取消的任务会正常 complete（不执行 action），不会抛错，
///   因此 fire-and-forget 的 [add] 在 [clear] 后也不会出现未捕获异步错误
class SJSerialQueue {
  /// 等待执行的任务
  final Queue<_SerialTask> _pending = Queue<_SerialTask>();

  /// 是否有任务正在执行
  bool _running = false;

  /// 是否空闲（无执行中、无等待中）
  bool get isIdle => !_running && _pending.isEmpty;

  /// 是否有任务正在执行
  bool get isRunning => _running;

  /// 等待中的任务数量（不含正在执行的）
  int get pendingCount => _pending.length;

  /// 入队并按序执行 [action]。
  /// 若在开始前被 [clear]，则 Future 直接完成且不执行 [action]。
  Future<void> add(FutureOr<void> Function() action) {
    final Completer<void> completer = Completer<void>();
    _pending.add(
      _SerialTask(
        run: () async {
          try {
            await action();
            if (!completer.isCompleted) {
              completer.complete();
            }
          } catch (e, s) {
            if (!completer.isCompleted) {
              completer.completeError(e, s);
            }
          }
        },
        onCancel: () {
          // 静默完成：避免 completeError 在无人 await 时变成未捕获异步错误
          if (!completer.isCompleted) {
            completer.complete();
          }
        },
      ),
    );
    _pump();
    return completer.future;
  }

  /// 丢弃所有尚未开始的任务；正在执行的任务会继续跑完。
  void clear() {
    while (_pending.isNotEmpty) {
      _pending.removeFirst().onCancel();
    }
  }

  Future<void> _pump() async {
    if (_running) return;
    _running = true;
    try {
      while (_pending.isNotEmpty) {
        final _SerialTask job = _pending.removeFirst();
        await job.run();
      }
    } finally {
      _running = false;
      // clear/add 与 finally 交错时，可能又有新任务入队
      if (_pending.isNotEmpty) {
        _pump();
      }
    }
  }
}

class _SerialTask {
  _SerialTask({
    required this.run,
    required this.onCancel,
  });

  final Future<void> Function() run;
  final void Function() onCancel;
}
