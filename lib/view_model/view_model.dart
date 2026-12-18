import 'package:flutter/widgets.dart';

export 'package:flutter/widgets.dart';
export 'package:flutter/material.dart';

part 'data_model.dart';

/// View Model
class SJViewModel extends ChangeNotifier {
  /// 释放标记
  bool _isDisposed = false;

  /// 唯一标识
  String? _uniqueId;

  String get uniqueId => _uniqueId ??= UniqueKey().toString();

  /// 刷新
  void refresh({VoidCallback? funcCalledSynchronously}) {
    funcCalledSynchronously?.call();
    notifyListeners();
  }

  /// 添加监听器
  @override
  void addListener(VoidCallback listener) {
    if (_isDisposed) {
      return;
    }

    super.addListener(listener);
  }

  /// 删除监听器
  @override
  void removeListener(VoidCallback listener) {
    if (_isDisposed) {
      return;
    }

    super.removeListener(listener);
  }

  /// 添加监听器（V2）
  VoidCallback addListenerV2(VoidCallback listener) {
    addListener(listener);
    return () => removeListener(listener);
  }

  /// 删除监听器（V2）
  void removeListenerV2(VoidCallback? listener) {
    listener?.call();
  }

  /// 通知所有监听器
  @override
  void notifyListeners() {
    if (_isDisposed) {
      return;
    }

    super.notifyListeners();
  }

  /// 对象释放
  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}

/// Widget
class SJWidget<T extends SJViewModel> extends StatefulWidget {
  const SJWidget(this.vm, {super.key, this.others = const [], this.builder});

  /// View Model
  final T vm;

  /// 其它的 View Model
  final List<T> others;

  /// 自定义视图
  final Widget Function(BuildContext context)? builder;

  @override
  State<StatefulWidget> createState() => SJWidgetState();
}

/// Widget State
class SJWidgetState<T extends SJWidget> extends State<T> {
  /// 监听器
  late VoidCallback _listener;

  @override
  void initState() {
    super.initState();

    /* 添加监听 */
    _listener = () {
      refresh();
    };
    widget.vm.addListener(_listener);
    for (final SJViewModel model in widget.others) {
      model.addListener(_listener);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void didUpdateWidget(T oldWidget) {
    /* 更新监听 */
    oldWidget.vm.removeListener(_listener);
    for (final SJViewModel model in oldWidget.others) {
      model.removeListener(_listener);
    }
    widget.vm.addListener(_listener);
    for (final SJViewModel model in widget.others) {
      model.addListener(_listener);
    }

    super.didUpdateWidget(oldWidget);
  }

  @override
  void dispose() {
    /* 删除监听 */
    widget.vm.removeListener(_listener);
    for (final SJViewModel model in widget.others) {
      model.removeListener(_listener);
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.builder != null) {
      return widget.builder!(context);
    }

    // implement build
    throw UnimplementedError();
  }

  /// 刷新
  void refresh({VoidCallback? funcCalledSynchronously}) {
    if (mounted) {
      if (funcCalledSynchronously != null) {
        setState(funcCalledSynchronously);
      } else {
        setState(() {});
      }
    }
  }
}
