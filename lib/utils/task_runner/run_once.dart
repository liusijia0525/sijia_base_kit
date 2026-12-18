import 'dart:async';

/// 只执行一次：无论调用多少次，[action] 只会真正执行第一回。
/// - 首次失败也视为已执行，不会自动重试
/// - [run] 支持同步/异步；并发调用共用同一次执行，后续调用等待首次完成
/// - [sync] 同步执行，后续调用直接返回首次结果
class SJRunOnce {
  /// 是否已经启动过（含执行中 / 已完成 / 已失败）
  bool _hasRun = false;

  /// 首次结果是否已落盘（成功或失败）。未落盘表示仍在执行中。
  bool _settled = false;

  /// 首次成功的返回值
  Object? _value;

  /// 首次失败的错误
  Object? _error;

  /// 首次失败的堆栈
  StackTrace? _errorStackTrace;

  /// 首次执行对应的 Future，完成后也可复用
  Future<dynamic>? _future;

  /// 是否已经启动过（含执行中 / 已完成 / 已失败）
  bool get hasRun => _hasRun;

  /// 执行 [action]。
  /// 多次调用只会跑第一回，并返回同一次执行的结果。
  Future<T> run<T>(FutureOr<T> Function() action) {
    final Future<dynamic>? future = _future;
    if (future != null) {
      return future.then((value) => value as T);
    }
    if (_hasRun) {
      return _asFuture<T>();
    }
    _hasRun = true;
    try {
      final FutureOr<T> result = action();
      if (result is Future<T>) {
        _future = result;
        result.then(_rememberValue, onError: _rememberError);
        return result;
      }
      _rememberValue(result);
      final Future<T> completed = Future<T>.value(result);
      _future = completed;
      return completed;
    } catch (e, s) {
      _rememberError(e, s);
      final Future<T> failed = Future<T>.error(e, s);
      _future = failed;
      failed.ignore();
      return failed;
    }
  }

  /// 同步执行 [action]。
  /// 已执行过则返回首次结果，不再调用 [action]。
  T runSync<T>(T Function() action) {
    if (_hasRun) {
      return _asValue<T>();
    }
    _hasRun = true;
    try {
      final T value = action();
      _rememberValue(value);
      _future ??= Future<T>.value(value);
      return value;
    } catch (e, s) {
      _rememberError(e, s);
      final Future<dynamic> failed = Future<dynamic>.error(e, s);
      failed.ignore();
      _future ??= failed;
      rethrow;
    }
  }

  Future<T> _asFuture<T>() {
    if (!_settled) {
      return _pendingError<T>();
    }
    if (_error != null) {
      final Future<dynamic>? future = _future;
      if (future != null) {
        return future.then((value) => value as T);
      }
      return _pendingError<T>(_error, _errorStackTrace);
    }
    return Future<T>.value(_value as T);
  }

  T _asValue<T>() {
    if (!_settled) {
      throw StateError('Once.run is still in progress');
    }
    if (_error != null) {
      Error.throwWithStackTrace(_error!, _errorStackTrace ?? StackTrace.empty);
    }
    return _value as T;
  }

  Future<T> _pendingError<T>([Object? error, StackTrace? stackTrace]) {
    final Future<T> failed = Future<T>.error(
      error ?? StateError('Once.run is still in progress'),
      stackTrace,
    );
    failed.ignore();
    return failed;
  }

  void _rememberValue(Object? value) {
    _value = value;
    _settled = true;
  }

  void _rememberError(Object error, StackTrace stackTrace) {
    _error = error;
    _errorStackTrace = stackTrace;
    _settled = true;
  }
}
