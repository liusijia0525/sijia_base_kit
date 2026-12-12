//
//  SJUserInfo.swift
//  App4iOS
//
//  Created by Sijia on 2024/4/26.
//

import Foundation
import sijia_base_kit

@MainActor
@objc class SJUserInfo: NSObject {
    @objc private static var map: NSMutableDictionary = NSMutableDictionary()
    @objc private static var _userId: Int = 0
    @objc private static var _userUUID: String = ""

    @objc static public func toMap() -> NSDictionary {
        return map as NSDictionary
    }

    @objc static public func update(_ dict: NSDictionary?) {
        guard let userInfo = SJArgumentParser.getDictionaryFromArgs(dict, key: "userInfo") else {
            return
        }
        map.removeAllObjects()
        map.addEntries(from: userInfo)
        _userId = SJArgumentParser.getIntegerFromArgs(map, key: "id", value: 0)
        _userUUID = SJArgumentParser.getStringFromArgs(map, key: "public_id", value: "")
    }

    @objc static public func userId() -> String {
        return String(_userId)
    }

    @objc static public func userUUID() -> String {
        return _userUUID
    }

    @objc static public func userName() -> String {
        return ""
    }

    @objc static public func userNick() -> String {
        return SJArgumentParser.getStringFromArgs(map, key: "nickname", value: "")
    }

    @objc static public func userAvatar() -> String {
        return SJArgumentParser.getStringFromArgs(map, key: "avatar", value: "")
    }

    @objc static public func userMobileNumber() -> String {
        return SJArgumentParser.getStringFromArgs(map, key: "mobile", value: "")
    }

    @objc static public func userEmailAddress() -> String {
        return ""
    }

    @objc static public func token() -> String {
        return SJArgumentParser.getStringFromArgs(map, key: "token", value: "")
    }

}
