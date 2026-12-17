import OnLaunch
import SwiftUI

/// Keeps dialog ownership and notice presentation state local to each example window.
struct ContentView: View {
    @State private var showsAppDialog = false
    @State private var appOwnsPresentation = false
    @State private var isPresentingNotice = false

    var body: some View {
        VStack {
            Button("Check for new messages") {
                OnLaunch.check()
            }
            Button("Open app dialog") {
                appOwnsPresentation = true
                showsAppDialog = true
            }
            .disabled(isPresentingNotice)
        }
        .frame(minWidth: 640, minHeight: 480)
        .sheet(
            isPresented: $showsAppDialog, onDismiss: { appOwnsPresentation = false },
            content: {
                VStack {
                    Text("Notices wait until this dialog finishes dismissing.")
                    Button("Check for messages while this dialog is open") { OnLaunch.check() }
                    Button("Close") { showsAppDialog = false }
                }
                .padding()
            }
        )
        .configureOnLaunch(
            presentationPolicy: appOwnsPresentation ? .deferred : .automatic, isPresented: $isPresentingNotice
        ) { options in
            options.publicKey = "K2UX4fVPFyixVaeLn8Fky_uWhjMr-frADqKqpOCZW2c"
            // Required by the OPEN_APP_IN_APP_STORE action.
            options.appStoreId = 409_201_541
        }
    }
}
