import AppKit
import OnLaunch

@main
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow?

    func applicationDidFinishLaunching(_: Notification) {
        let controller = ViewController()
        let window = NSWindow(contentViewController: controller)
        window.title = "OnLaunch AppKit Example"
        window.setContentSize(NSSize(width: 640, height: 480))
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.center()
        window.makeKeyAndOrderFront(nil)
        self.window = window

        OnLaunch.configure { options in
            options.publicKey = "K2UX4fVPFyixVaeLn8Fky_uWhjMr-frADqKqpOCZW2c"
            options.hostViewController = controller
            // Required by the OPEN_APP_IN_APP_STORE action.
            options.appStoreId = 409_201_541
        }
    }

    func applicationDidBecomeActive(_: Notification) {
        OnLaunch.check()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool { true }
}
