//
//  SJPlatformInfo.swift
//  App4iOS
//
//  Created by Sijia on 2024/5/16.
//

import Foundation

@MainActor
@objc class SJPlatformInfo: NSObject {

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
        if let versionName = Bundle.main.infoDictionary?["app_flutter_version"] as? String {
            return versionName
        }
        return "1.0.0+1"
    }

    @objc static public func channel() -> String {
        return "APPSTORE"
    }

    @objc static public func serverEnv() -> String {
        if let versionName = Bundle.main.infoDictionary?["app_server_env"] as? String {
            return versionName
        }
        return "prod"
    }

    @objc static public func appBuildUser() -> String {
        if let buildUser = Bundle.main.infoDictionary?["app_build_user"] as? String {
            return buildUser
        }
        return ""
    }
    
    @objc static public func appBuildBranch() -> String {
        if let buildBranch = Bundle.main.infoDictionary?["app_build_branch"] as? String {
            return buildBranch
        }
        return ""
    }

    @objc static public func appBuildTime() -> String {
        if let buildTime = Bundle.main.infoDictionary?["app_build_time"] as? String {
            return buildTime
        }
        return ""
    }
}
