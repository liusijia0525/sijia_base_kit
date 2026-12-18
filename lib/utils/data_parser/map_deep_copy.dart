/// 深复制 Map。
///
/// 只产出 JSON 支持的类型。嵌套的 Map、List 会递归复制，环会被截断。
class SJMapDeepCopy {
  /// 复制 [source]，嵌套的 Map 和 List 会一起复制。
  static Map<String, dynamic> copy(Map source) {
    return _copyJsonValue(source, Set<Object>.identity()) as Map<String, dynamic>;
  }

  /// 只产出 JSON 支持的类型。
  /// [visiting] 用于检测环。
  static dynamic _copyJsonValue(dynamic value, Set<Object> visiting) {
    if (value == null || value is bool || value is String) {
      return value;
    }
    if (value is num) {
      if (value is double && (value.isNaN || value.isInfinite)) {
        return null;
      }
      return value;
    }
    if (value is Map || value is List) {
      if (!visiting.add(value)) {
        return null;
      }
      try {
        if (value is Map) {
          final Map<String, dynamic> result = <String, dynamic>{};
          for (final MapEntry entry in value.entries) {
            final Object? key = entry.key;
            if (key == null) {
              continue;
            }
            result[key.toString()] = _copyJsonValue(entry.value, visiting);
          }
          return result;
        }
        return (value as List).map((dynamic item) => _copyJsonValue(item, visiting)).toList();
      } finally {
        visiting.remove(value);
      }
    }
    return value.toString();
  }
}
