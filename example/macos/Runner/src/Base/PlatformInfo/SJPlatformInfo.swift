//
//  SJPlatformInfo.swift
//  App4iOS
//
//  Created by Sijia on 2024/5/16.
//

import Foundation

@MainActor
@objc class SJPlatformInfo: NSObject {
    private static func getBuildSetting(_ key: String, fallback: String = "") -> String {
        guard let value = Bundle.main.infoDictionary?[key] as? String, !value.isEmpty else {
            return fallback
        }
        return value
    }

    @objc static public func isDebug() -> Bool {
#if DEBUG
        return true
#else
        return false
#endif
    }

    @objc static public func appId() -> String {
        return Bundle.main.bundleIdentifier ?? ""
    }

    @objc static public func appName() -> String {
        if let displayName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String,
           !displayName.isEmpty {
            return displayName
        }
        if let bundleName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String,
           !bundleName.isEmpty {
            return bundleName
        }
        return ""
    }

    @objc static public func appVersionName() -> String {
        if let versionName = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
            return versionName
        }
        return "1.0.0"
    }

    @objc static public func appVersionCode() -> Int {
        if let versionCodeStr = Bundle.main.infoDictionary?["CFBundleVersion"] as? String {
            if let versionCodeInt = Int(versionCodeStr) {
                return versionCodeInt
            }
        }
        return 1
    }

    @objc static public func flutterVersion() -> String {
        return getBuildSetting("flutter_version", fallback: "\(appVersionName())+\(appVersionCode())")
    }

    @objc static public func channel() -> String {
        return getBuildSetting("channel", fallback: "macOS")
    }

    @objc static public func serverEnv() -> String {
        return getBuildSetting("server_env", fallback: "prod")
    }

    @objc static public func appBuildUser() -> String {
        return getBuildSetting("app_build_user")
    }

    @objc static public func appBuildTime() -> String {
        return getBuildSetting("app_build_time")
    }

    @objc static public func appBuildBranch() -> String {
        return getBuildSetting("app_build_branch")
    }
}
