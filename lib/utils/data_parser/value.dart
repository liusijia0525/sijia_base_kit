import 'package:flutter/foundation.dart';

///
T? asT<T extends Object>(dynamic value) {
  /// 类型判断
  if (value is T) {
    return value;
  }

  /// 类型转换
  try {
    final String type = T.toString();
    if (type == "String") {
      final String valueS = value.toString();
      return valueS as T;
    } else if (type == "bool") {
      final String valueS = value.toString().toLowerCase();
      if (valueS == 'true' || valueS == 'yes' || valueS == '1') {
        return true as T;
      } else if (valueS == 'false' || valueS == 'no' || valueS == '0') {
        return false as T;
      }
    } else if (type == "int") {
      final String valueS = value.toString();
      final int? valueI = int.tryParse(valueS);
      if (valueI != null) {
        return valueI as T;
      } else {
        final double? valueF = double.tryParse(valueS);
        if (valueF != null) {
          return valueF.toInt() as T;
        }
      }
    } else if (type == "double") {
      final String valueS = value.toString();
      return double.parse(valueS) as T;
    } else if (type == "DateTime") {
      final String valueS = value.toString();
      return DateTime.parse(valueS) as T;
    }
  } catch (e, s) {
    if (kDebugMode) {
      print('asT:: Exception Details:\n $e');
      print('asT:: Stack Trace:\n $s');
    }
  }
  return null;
}
