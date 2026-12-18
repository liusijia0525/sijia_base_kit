import AppKit
import FlutterMacOS
import sijia_base_kit

class MainFlutterWindow: NSWindow {
    func installFlutter() {
        let controller = FlutterViewController()
        let windowFrame = frame
        contentViewController = controller
        setFrame(windowFrame, display: true)
        RegisterGeneratedPlugins(registry: controller)
        ConfigureMacDeepHost(controller.engine.binaryMessenger)
        // The plugin can observe the launch before the Flutter window is visible.
        // Synchronize the shared native state once the window has been installed.
        SJPlatformInfoUtils.shared().appEnterForeground()
    }
}
