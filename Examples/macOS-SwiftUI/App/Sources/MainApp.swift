import OnLaunch
import SwiftUI

@main
struct MainApp: App {
    var body: some Scene {
        WindowGroup {
            Button("Check for new messages") {
                OnLaunch.check()
            }
            .frame(minWidth: 640, minHeight: 480)
            .configureOnLaunch { options in
                options.publicKey = "K2UX4fVPFyixVaeLn8Fky_uWhjMr-frADqKqpOCZW2c"
                // Required by the OPEN_APP_IN_APP_STORE action.
                options.appStoreId = 409_201_541
            }
        }
    }
}
