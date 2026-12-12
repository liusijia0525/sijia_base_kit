import Flutter
import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    private var flutterEngine: FlutterEngine?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else {
            return
        }

        let engine = FlutterEngine(name: "sijia_base_kit_example")
        engine.run()
        GeneratedPluginRegistrant.register(with: engine)
        ConfigureDeepHost(engine.binaryMessenger)

        let flutterViewController = FlutterViewController(
            engine: engine,
            nibName: nil,
            bundle: nil
        )
        let hostWindow = UIWindow(windowScene: windowScene)
        hostWindow.rootViewController = flutterViewController
        window = hostWindow
        flutterEngine = engine
        hostWindow.makeKeyAndVisible()

        (UIApplication.shared.delegate as? AppDelegate)?.flutterEngineDidInitialize()
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        SJFlutterPluginHelper.appEnterForeground()
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        SJFlutterPluginHelper.appEnterBackground()
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        SJFlutterPluginHelper.sendNotification("appDidBecomeActive", info: nil)
    }

    func sceneWillResignActive(_ scene: UIScene) {
        SJFlutterPluginHelper.sendNotification("appWillResignActive", info: nil)
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        flutterEngine = nil
    }
}
