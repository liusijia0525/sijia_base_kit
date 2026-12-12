import Alamofire
import Foundation
import sijia_base_kit

@MainActor
@objcMembers
final class SJNetworkReachability: NSObject {
    static let shared = SJNetworkReachability()

    private let manager = NetworkReachabilityManager()
    private var isObserving = false

    func startObserver() {
        guard !isObserving, let manager else { return }
        isObserving = manager.startListening(onQueue: .main) { status in
            let state = Self.state(for: status)
            SJNetworkUtils.shared().onNetworkChanged(state == 2 || state == 3, networkState: state)
        }
    }

    func isAvailable() -> Bool {
        manager?.isReachable ?? false
    }

    func networkState() -> Int {
        Self.state(for: manager?.status ?? .unknown)
    }

    private nonisolated static func state(for status: NetworkReachabilityManager.NetworkReachabilityStatus) -> Int {
        switch status {
        case .notReachable: return 0
        case .unknown: return 1
        case .reachable(.ethernetOrWiFi): return 2
        case .reachable(.cellular): return 3
        }
    }
}
