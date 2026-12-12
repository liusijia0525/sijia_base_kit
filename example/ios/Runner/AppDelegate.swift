import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
    private var launchNotificationPending = false

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        addNotificationObserver()
        setupFlutterPlugin()
        launchNotificationPending = true
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    override func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(
            name: "Default Configuration",
            sessionRole: connectingSceneSession.role
        )
        configuration.sceneClass = UIWindowScene.self
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }

    func flutterEngineDidInitialize() {
        if launchNotificationPending {
            launchNotificationPending = false
            SJFlutterPluginHelper.sendNotification("appDidFinishLaunching", info: nil)
        }
        SJFlutterPluginHelper.appEnterForeground()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private func setupFlutterPlugin() {
        SJFlutterPluginSetup.setup()
        SJNetworkReachability.shared.startObserver()
    }

    private func addNotificationObserver() {
        let center = NotificationCenter.default
        let notifications: [Notification.Name] = [
            UIApplication.willTerminateNotification,
            UIApplication.userDidTakeScreenshotNotification,
        ]
        for name in notifications {
            center.addObserver(
                self,
                selector: #selector(onApplicationNotification(_:)),
                name: name,
                object: nil
            )
        }
    }

    @objc private func onApplicationNotification(_ notification: Notification) {
        let eventName: String?
        switch notification.name {
        case UIApplication.willTerminateNotification:
            eventName = "appWillTerminate"
        case UIApplication.userDidTakeScreenshotNotification:
            eventName = "onUserDidTakeScreenshot"
        default:
            eventName = nil
        }

        if let eventName {
            SJFlutterPluginHelper.sendNotification(eventName, info: nil)
        }
    }
}
