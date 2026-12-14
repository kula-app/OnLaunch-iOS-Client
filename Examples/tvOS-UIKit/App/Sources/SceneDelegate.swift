import OnLaunch
import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo _: UISceneSession, options _: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = ViewController()
        window.makeKeyAndVisible()
        self.window = window

        OnLaunch.configure { options in
            options.publicKey = "K2UX4fVPFyixVaeLn8Fky_uWhjMr-frADqKqpOCZW2c"
            options.hostScene = scene
            options.shouldCheckOnConfigure = false
            // Required by the OPEN_APP_IN_APP_STORE action.
            options.appStoreId = 409_201_541
        }
    }

    func sceneDidBecomeActive(_: UIScene) {
        OnLaunch.check()
    }
}
