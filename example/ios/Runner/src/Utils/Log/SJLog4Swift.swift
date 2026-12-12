//
//  SJLog4Swift.swift
//  App4iOS
//
//  Created by Sijia on 2024/3/18.
//

import Foundation

@inlinable func LogD(_ items: Any...,
                     dict: Dictionary<AnyHashable, Any>? = [:],
                     tag: String,
                     tag1: String = "",
                     tag2: String = "",
                     tag3: String = "",
                     fileName: String = #file,
                     funcName: String =  #function,
                     lineNumber: Int = #line) {
#if DEBUG
    let className : String = ((fileName as NSString).pathComponents.last! as NSString).replacingOccurrences(of: "swift", with: "")
    var msg = "\(className)\(funcName)[\(lineNumber)]"
    for (index, item) in items.enumerated(){
        //
        if index == 0 {
            msg = msg + ": "
        } else {
            msg = msg + ", "
        }
        //
        if let item = item as? String {
            msg = msg + item
        } else if let item = item as? Bool {
            msg = msg + String(item)
        } else if let item = item as? Int {
            msg = msg + String(item)
        } else if let item = item as? Float {
            msg = msg + String(item)
        } else if let item = item as? Double {
            msg = msg + String(item)
        }
    }
    SJLog.send(msg, dict: dict, level: .debug, tag: tag, tag1: tag1, tag2: tag2, tag3: tag3)
#endif
}

@inlinable func LogI(_ msg: String,
                     dict: Dictionary<AnyHashable, Any>? = [:],
                     tag: String,
                     tag1: String = "",
                     tag2: String = "",
                     tag3: String = "") {
    SJLog.send(msg, dict: dict, level: .info, tag: tag, tag1: tag1, tag2: tag2, tag3: tag3)
}

@inlinable func LogE(_ msg: String,
                     dict: Dictionary<AnyHashable, Any>? = [:],
                     tag: String,
                     tag1: String = "",
                     tag2: String = "",
                     tag3: String = "") {
    SJLog.send(msg, dict: dict, level: .error, tag: tag, tag1: tag1, tag2: tag2, tag3: tag3)
}

// Log Module
enum SJLogModule: String {
    /// App生命周期
    case appLifecycle = "AppLifecycle"
    /// 网络状态
    case networkStatus = "NetworkStatus"
    /// crash
    case appCrash = "WICrash"
    /// 音视频播放
    case appStream = "AppStream"
}

extension SJLog {
    
    static func log(_ msg: String,
                    dict: Dictionary<AnyHashable, Any>? = [:],
                    level: SJAppLogLevel,
                    tag: String,
                    tag1: String = "",
                    tag2: String = "",
                    tag3: String = "") {
        SJLog.send(msg,
                   dict: dict,
                   level: level,
                   tag: tag,
                   tag1: tag1,
                   tag2: tag2,
                   tag3: tag3)
    }
    
    static func log(_ msg: String,
                    extra: String? = "",
                    level: SJAppLogLevel,
                    tag: String,
                    tag1: String = "",
                    tag2: String = "",
                    tag3: String = "") {
        SJLog.send(msg,
                   extra: extra,
                   level: level,
                   tag: tag,
                   tag1: tag1,
                   tag2: tag2,
                   tag3: tag3)
    }
}
