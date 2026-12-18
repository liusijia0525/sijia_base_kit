//
//  SJNetworkReachability.swift
//  App4iOS
//
//  Created by Sijia on 2024/4/16.
//

import Foundation
import Alamofire

@MainActor
@objcMembers
final class SJNetworkReachability: NSObject {
    @objc static let shared = SJNetworkReachability()

    private let reachabilityManager = Alamofire.NetworkReachabilityManager(host: "www.baidu.com")
    private var isObserving = false

    @objc func startObserver() {
        guard !isObserving else { return }
        isObserving = true
        LogD("SJNetworkReachability, startObserver()", dict: [:], tag: "NetworkStatus")
        reachabilityManager?.startListening(onQueue: .main, onUpdatePerforming: { status in
            switch status {
            case .notReachable:
                LogI("Network is Unavailable", dict: [:], tag: "NetworkStatus")
                SJFlutterPluginHelper.onNetworkChanged(false, networkState: 0)
            case .unknown:
                LogI("Network is Unknown", dict: [:], tag: "NetworkStatus")
                SJFlutterPluginHelper.onNetworkChanged(true, networkState: 1)
            case .reachable(.ethernetOrWiFi):
                LogI("Network is WiFi", dict: [:], tag: "NetworkStatus")
                SJFlutterPluginHelper.onNetworkChanged(true, networkState: 2)
            case .reachable(.cellular):
                LogI("Network is Cellular", dict: [:], tag: "NetworkStatus")
                SJFlutterPluginHelper.onNetworkChanged(true, networkState: 3)
            }
        })
    }
    
    // 是否可用
    @objc func isAvailable()-> Bool {
        return reachabilityManager?.isReachable ?? false
    }

    // 是否可用
    @objc func isNotAvailable()-> Bool {
        return !isAvailable()
    }
    
    // 0:异常, 1:未知, 2:WiFi, 3:蜂窝
    @objc func networkState()-> Int {
        switch reachabilityManager?.status {
        case .notReachable:
            return 0
        case .unknown:
            return 1
        case .reachable(.ethernetOrWiFi):
            return 2
        case .reachable(.cellular):
            return 3
        case .none:
            return 1
        }
    }
    
    // 0:异常, 1:未知, 2:WiFi, 3:蜂窝
    @objc func networkStateString()-> String {
        switch reachabilityManager?.status {
        case .notReachable:
            return "Unavailable"
        case .unknown :
            return "Unknown"
        case .reachable(.ethernetOrWiFi):
            return "WiFi"
        case .reachable(.cellular):
            return "Cellular"
        case .none:
            return "Unknown"
        }
    }
}
