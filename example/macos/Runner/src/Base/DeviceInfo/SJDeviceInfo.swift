import Darwin
import Foundation

@MainActor
@objc final class SJDeviceInfo: NSObject {
    @objc static let sessionId = UUID().uuidString

    @objc static let deviceId: String = {
        let key = "Sijia-DeviceId"
        let defaults = UserDefaults.standard
        if let saved = defaults.string(forKey: key), !saved.isEmpty {
            return saved
        }
        let id = UUID().uuidString
        defaults.set(id, forKey: key)
        return id
    }()

    private static let modelName: String = {
        var size = 0
        guard sysctlbyname("hw.model", nil, &size, nil, 0) == 0, size > 0 else { return "Mac" }
        var bytes = [UInt8](repeating: 0, count: size)
        guard sysctlbyname("hw.model", &bytes, &size, nil, 0) == 0 else { return "Mac" }
        return String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
    }()

    @objc static func deviceInfo() -> [String: String] {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return [
            "deviceBrand": "Apple",
            "deviceModel": modelName,
            "systemName": "macOS",
            "systemVersion": "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)",
            "idfv": "",
        ]
    }
}
