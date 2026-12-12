//
//  SJDeviceInfo.swift
//  App4iOS
//
//  Created by Sijia on 2024/4/11.
//

import Foundation
import KeychainAccess
import AppTrackingTransparency
import AdSupport

@MainActor
@objc class SJDeviceInfo: NSObject {
    
    // IDFV，应用开发商标识符
    @objc private static var _idfv: String?
    // IDFA，广告标识符
    @objc private static var _idfa: String?
    // 设备标识
    @objc private static var _deviceId: String?
    // 会话标识（一次启动）
    @objc private static let _sessionId: String = UUID().uuidString
    
    // MARK: 会话标识（一次启动）
    @objc static public func sessionId() -> String {
        return _sessionId
    }
    
    // MARK: 设备标识
    @objc static public func deviceId() -> String {
        // 内存
        if let uuid = _deviceId {
            return uuid
        }
        
        // Keychain
        if let bundleId = Bundle.main.bundleIdentifier {
            let keychain = Keychain(service: bundleId)
            if let uuid = keychain["Sijia-DeviceId"] {
                _deviceId = uuid
                return uuid
            }
        }
        
        // IDFV，应用开发商标识符
        if let uuid = UIDevice.current.identifierForVendor?.uuidString {
            saveDeviceId(uuid)
            return uuid
        }
        
        // UUID
        let uuid = UUID().uuidString
        saveDeviceId(uuid)
        return uuid
    }
    
    @objc static private func saveDeviceId(_ uuid: String) {
        _deviceId = uuid
        if let bundleId = Bundle.main.bundleIdentifier {
            let keychain = Keychain(service: bundleId)
            keychain["Sijia-DeviceId"] = uuid
        }
    }
    
    // MARK: IDFV，应用开发商标识符
    @objc static public func idfv() -> String? {
        if let uuid = _idfv {
            return uuid
        }
        if let uuid = UIDevice.current.identifierForVendor?.uuidString {
            _idfv = uuid
        }
        return _idfv
    }
    
}
