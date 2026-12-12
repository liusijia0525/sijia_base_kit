extension SJStringParser on String {
  /// String to int
  int? toInt() {
    try {
      return int.parse(this);
    } catch (e) {
      return null;
    }
  }

  /// String to double
  double? toDouble() {
    try {
      return double.parse(this);
    } catch (e) {
      return null;
    }
  }

  /// String to bool
  bool? toBool() {
    switch (toLowerCase()) {
      case 'true':
        return true;
      case 'yes':
        return true;
      case '1':
        return true;
      case 'false':
        return false;
      case 'no':
        return false;
      case '0':
        return false;
      default:
        return null;
    }
  }

  /// Key & Value
  List<String>? toKeyValue() {
    List<String> list = split(':');
    if (list.length != 2) {
      return null;
    }
    list[0] = list[0].trim();
    list[1] = list[1].trim();
    return list;
  }

  /// {x1: 0.0; x2: #FFFFFF}
  Map<String, String> toMap() {
    // 去掉首尾空格
    if (startsWith(' ') || endsWith(' ')) {
      return trim().toMap();
    }

    // 如果是Map，就去掉首尾的{}
    if (startsWith('{') && endsWith('}')) {
      return substring(1, length - 1).toMap();
    }

    // 解析
    Map<String, String> result = {};
    List<String> list = split(';');
    for (String item in list) {
      List<String>? kv = item.toKeyValue();
      if (kv != null) {
        result[kv[0]] = kv[1];
      }
    }
    return result;
  }

  /// {x1:0.0; x2:#FFFFFF; x3:{e:1; f:2; g:3;}; x4:[{a:1; b:2;},{c:3; d:4;}]}
  /// 1. 以 ; 分割
  /// 2. 以 : 分割
  /// 3. 如果是 { 开头的，就是一个对象，需要递归解析
  /// 4. 如果是 [ 开头的，就是一个数组，需要递归解析
  Map<String, String> toMapV2() {
    // 去掉首尾空格
    if (startsWith(' ') || endsWith(' ')) {
      return trim().toMapV2();
    }

    // 如果是Map，就去掉首尾的{}
    if (startsWith('{') && endsWith('}')) {
      return substring(1, length - 1).toMapV2();
    }

    // 解析
    Map<String, String> result = {};
    List<String> stack = [];
    String key = ''; // 缓存key值
    int begin = 0; // 开始位置
    int split = -1; // 分割位置
    for (int i = 0; i < length; i++) {
      var c = this[i];
      switch (c) {
        case '{':
          stack.add('}');
          break;
        case '}':
          if (stack.isNotEmpty && stack.last == c) {
            stack.removeLast();
          }
          break;
        case '[':
          stack.add(']');
          break;
        case ']':
          if (stack.isNotEmpty && stack.last == c) {
            stack.removeLast();
          }
          break;
        case ':':
          if (stack.isEmpty) {
            split = i;
            key = substring(begin, split).trim();
          }
          break;
        case ';':
          if (stack.isEmpty && split >= 0) {
            result[key] = substring(split + 1, i).trim();
            key = "";
            begin = i + 1;
            split = -1;
          }
          break;
      }
    }
    if (stack.isEmpty && split >= 0) {
      result[key] = substring(split + 1, length).trim();
    }
    return result;
  }

  /// [x1, x2, x3]
  List<String> toList() {
    // 去掉首尾空格
    if (startsWith(' ') || endsWith(' ')) {
      return trim().toList();
    }

    // 如果是数组，就去掉首尾的[]
    if (startsWith('[') && endsWith(']')) {
      return substring(1, length - 1).toList();
    }

    // 以 , 分割
    return split(',');
  }

  /// [,x1,x2:a,{x3:b},{x4:c;},{x5:d;x6:e},[{x7:f},{x8:g;x9:h},],]
  List<String> toListV2() {
    // 去掉首尾空格
    if (startsWith(' ') || endsWith(' ')) {
      return trim().toListV2();
    }

    // 如果是数组，就去掉首尾的[]
    if (startsWith('[') && endsWith(']')) {
      return substring(1, length - 1).toListV2();
    }

    // 解析
    List<String> result = [];
    List<String> stack = [];
    int begin = 0; // 开始位置
    for (int i = 0; i < length; i++) {
      var c = this[i];
      switch (c) {
        case '{':
          stack.add('}');
          break;
        case '}':
          if (stack.isNotEmpty && stack.last == c) {
            stack.removeLast();
          }
          break;
        case '[':
          stack.add(']');
          break;
        case ']':
          if (stack.isNotEmpty && stack.last == c) {
            stack.removeLast();
          }
          break;
        case ',':
          if (stack.isEmpty) {
            String value = substring(begin, i).trim();
            if (value.isNotEmpty) {
              result.add(value);
            }
            begin = i + 1;
          }
          break;
      }
    }
    if (stack.isEmpty && begin < length) {
      result.add(substring(begin, length).trim());
    }
    return result;
  }
}
