import 'dart:math';
import 'package:uuid/uuid.dart';

/// 唯一标识
class SJUniqueKey {
  static const Uuid _uuid = Uuid();

  /// 唯一标识
  static String key() {
    String key = '${DateTime.now().microsecondsSinceEpoch}_';
    for (int i = 0; i < 3; i++) {
      key = "$key${Random().nextInt(10)}";
    }
    return key;
  }

  /// 唯一标识
  static String uuid() {
    return _uuid.v8();
  }
}
