import AppKit
import FlutterMacOS
import sijia_base_kit

@main
class AppDelegate: FlutterAppDelegate {
    override func applicationDidFinishLaunching(_ notification: Notification) {
        SJFlutterPluginSetup.setup()
        (mainFlutterWindow as? MainFlutterWindow)?.installFlutter()
        SJNetworkReachability.shared.startObserver()
        observeApplicationNotifications()

        super.applicationDidFinishLaunching(notification)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            SJNotificationUtils.shared().sendNotification("appDidFinishLaunching", info: nil)
        }
    }

    override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        true
    }

    private func observeApplicationNotifications() {
        let names = [
            NSApplication.willTerminateNotification,
            NSApplication.didBecomeActiveNotification,
            NSApplication.willResignActiveNotification,
        ]
        for name in names {
            NotificationCenter.default.addObserver(
                self, selector: #selector(onApplicationNotification(_:)), name: name, object: NSApp
            )
        }
    }

    @objc private func onApplicationNotification(_ notification: Notification) {
        let event: String
        switch notification.name {
        case NSApplication.willTerminateNotification: event = "appWillTerminate"
        case NSApplication.didBecomeActiveNotification: event = "appDidBecomeActive"
        case NSApplication.willResignActiveNotification: event = "appWillResignActive"
        default: return
        }
        SJNotificationUtils.shared().sendNotification(event, info: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
