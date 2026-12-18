part of 'view_model.dart';

/// Data Model
/// 参考：ValueNotifier
class SJDataModel<T> extends SJViewModel {
  /// 初始化
  SJDataModel(this.value) : _defaultValue = value;

  /// 带默认值的初始化
  SJDataModel.defaultValue(this.value, this._defaultValue);

  /// 存储数据对象
  T value;

  /// 1.缓存默认值，用于重置；
  /// 2.默认值可以是null。
  final T _defaultValue;

  /// 1.拷贝操作；
  /// 2.defaultValue不会因为data的修改而改变。
  SJDataModel<T> clone() {
    return SJDataModel.defaultValue(value, _defaultValue);
  }

  /// 1.拷贝操作；
  /// 2.defaultValue不会因为data的修改而改变。
  SJDataModel<T> copyWith(T data) {
    return SJDataModel.defaultValue(data, _defaultValue);
  }

  /// 1.更新操作；
  /// 2.只更新data，不更新defaultValue。
  void fromWith(SJDataModel<T> dataModel) {
    value = dataModel.value;
    notifyListeners();
  }

  /// 1.更新操作；
  /// 2.更新data，并刷新页面。
  void update(T data, {bool sync = true}) {
    value = data;
    if (sync) {
      notifyListeners();
    } else {
      Future(() {
        notifyListeners();
      });
    }
  }

  /// 1.重置操作；
  /// 2.用defaultValue更新data，并刷新页面。
  void reset() {
    value = _defaultValue;
    notifyListeners();
  }
}
