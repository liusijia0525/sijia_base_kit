import 'package:flutter/foundation.dart';
import 'string_parser.dart';

/// 按路径读写 Map。
///
/// 路径以 `.` 分段，列表下标写成 `[n]`。首尾空格和成对的 `${}` 会先去掉。
class SJMapPathValue {
  SJMapPathValue(this._map);

  final Map _map;

  /// 读取路径上的值。
  ///
  /// [activateStringParser] 为 true 时，字符串会按 [T] 转成 int、double 或 bool。
  T? getPathValue<T>(String? path, {bool activateStringParser = false}) {
    try {
      final List<String>? segments = _pathSegments(path);
      if (segments == null) {
        return null;
      }

      Object? current = _map;
      for (final String item in segments) {
        if (_isIndexSegment(item)) {
          final int? index = _segmentIndex(item);
          if (index == null || index < 0 || current is! List || index >= current.length) {
            return null;
          }
          current = current[index];
        } else if (current is Map && current[item] != null) {
          current = current[item];
        } else {
          return null;
        }
      }
      if (current is T) {
        return current;
      }

      // 兼容 String 解析
      if (activateStringParser && current is String) {
        if (T == int) {
          return current.toInt() as T?;
        } else if (T == double) {
          return current.toDouble() as T?;
        } else if (T == bool) {
          return current.toBool() as T?;
        }
      }
    } catch (e, s) {
      if (kDebugMode) {
        print('MapPathValue:: getPathValue() path: $path\n');
        print('MapPathValue:: getPathValue() Exception details:\n $e');
        print('MapPathValue:: getPathValue() Stack trace:\n $s');
      }
    }
    return null;
  }

  /// 按路径赋值。缺失的中间节点先建好，整条路径都能落下时再挂到父节点。
  void setPathValue(String? path, Object? obj) {
    final List<String>? segments = _pathSegments(path);
    if (segments == null) {
      return;
    }

    Object current = _map;
    for (int i = 0; i < segments.length; i++) {
      final String segment = segments[i];
      final bool isLast = i == segments.length - 1;

      if (_isIndexSegment(segment)) {
        final int? index = _segmentIndex(segment);
        if (index == null || index < 0 || current is! List) {
          return;
        }
        if (isLast) {
          if (index >= current.length) {
            return;
          }
          current[index] = obj;
          return;
        }
        if (index >= current.length) {
          return;
        }
        final Object? child = current[index];
        if (child == null) {
          final _PathNode chain = _chainFrom(segments, i + 1, obj);
          if (!chain.ok) {
            return;
          }
          current[index] = chain.value;
          return;
        }
        if (!_canDescend(child, segments[i + 1])) {
          return;
        }
        current = child;
        continue;
      }

      if (current is! Map) {
        return;
      }
      if (isLast) {
        current[segment] = obj;
        return;
      }
      final Object? child = current[segment];
      if (child == null) {
        final _PathNode chain = _chainFrom(segments, i + 1, obj);
        if (!chain.ok) {
          return;
        }
        current[segment] = chain.value;
        return;
      }
      if (!_canDescend(child, segments[i + 1])) {
        return;
      }
      current = child;
    }
  }

  /// 去掉首尾空格和成对的 `${}`，再按 `.` 拆成非空段。
  static List<String>? _pathSegments(String? path) {
    if (path == null) {
      return null;
    }
    String normalized = path.trim();
    while (normalized.startsWith('\${') && normalized.endsWith('}') && normalized.length >= 3) {
      normalized = normalized.substring(2, normalized.length - 1).trim();
    }
    if (normalized.isEmpty) {
      return null;
    }
    final List<String> segments = normalized.split('.').map((String item) => item.trim()).where((String item) => item.isNotEmpty).toList();
    if (segments.isEmpty) {
      return null;
    }
    return segments;
  }

  static bool _isIndexSegment(String segment) {
    return segment.startsWith('[') && segment.endsWith(']') && segment.length >= 2;
  }

  static int? _segmentIndex(String segment) {
    if (!_isIndexSegment(segment)) {
      return null;
    }
    return segment.substring(1, segment.length - 1).toInt();
  }

  static bool _canDescend(Object value, String nextSegment) {
    if (_isIndexSegment(nextSegment)) {
      return value is List;
    }
    return value is Map;
  }

  /// 从 [segments] 的 [index] 段开始构造子树。返回值就是父节点要保存的对象。
  static _PathNode _chainFrom(List<String> segments, int index, Object? obj) {
    final String segment = segments[index];
    final bool isLast = index == segments.length - 1;

    if (_isIndexSegment(segment)) {
      final int? listIndex = _segmentIndex(segment);
      if (listIndex != 0) {
        return const _PathNode.fail();
      }
      if (isLast) {
        return _PathNode.ok(<dynamic>[obj]);
      }
      final _PathNode child = _chainFrom(segments, index + 1, obj);
      if (!child.ok) {
        return const _PathNode.fail();
      }
      return _PathNode.ok(<dynamic>[child.value]);
    }

    final _PathNode child = isLast ? _PathNode.ok(obj) : _chainFrom(segments, index + 1, obj);
    if (!child.ok) {
      return const _PathNode.fail();
    }
    return _PathNode.ok(<String, dynamic>{segment: child.value});
  }
}

class _PathNode {
  const _PathNode.ok(this.value) : ok = true;

  const _PathNode.fail() : ok = false, value = null;

  final bool ok;
  final Object? value;
}
