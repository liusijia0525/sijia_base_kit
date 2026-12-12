/// List数据解析
extension SJListParser<T> on List<T> {
  T? getOrNull(int index) {
    if (index >= 0 && index < length) {
      return this[index];
    }
    return null;
  }

  T? findOrNull(bool Function(T element) block) {
    for (var i = length - 1; i >= 0; i--) {
      final element = this[i];
      if (block(element)) {
        return element;
      }
    }
    return null;
  }
}
