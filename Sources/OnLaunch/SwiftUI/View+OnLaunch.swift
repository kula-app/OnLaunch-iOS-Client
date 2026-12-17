import SwiftUI

/// Integrates OnLaunch with SwiftUI and coordinates notices with the app's other presentations.
@MainActor
public struct OnLaunchModifier: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var presentation = SwiftUIPresentation()
    @Binding private var isPresented: Bool

    private let isEnabled: Bool
    private let presentationPolicy: OnLaunch.PresentationPolicy
    private let checksOnActivation: Bool
    private let configurationHandler: OnLaunch.ConfigurationHandler

    fileprivate init(
        isEnabled: Bool, presentationPolicy: OnLaunch.PresentationPolicy, isPresented: Binding<Bool>,
        checksOnActivation: Bool,
        configurationHandler: @escaping OnLaunch.ConfigurationHandler
    ) {
        self.isEnabled = isEnabled
        self.presentationPolicy = presentationPolicy
        self._isPresented = isPresented
        self.checksOnActivation = checksOnActivation
        self.configurationHandler = configurationHandler
    }

    /// Observes scene activation and presents eligible messages without interrupting an existing notice.
    public func body(content: Content) -> some View {
        let listeningContent =
            content
            .onAppear {
                updateConfiguration()
                if scenePhase == .active {
                    presentation.sceneDidBecomeActive(checksOnActivation: checksOnActivation)
                }
            }
            .onReceive(presentation.$isPresented) { isPresented = $0 }
            .sheet(item: $presentation.presentedMessage, onDismiss: presentation.didDismiss) { message in
                presentation.messageView(for: message)
            }

        #if os(visionOS)
            listeningContent
                .onChange(of: isEnabled) {
                    updateConfiguration()
                }
                .onChange(of: presentationPolicy) {
                    updateConfiguration()
                }
                .onChange(of: scenePhase) {
                    if scenePhase == .active {
                        presentation.sceneDidBecomeActive(checksOnActivation: checksOnActivation)
                    }
                }
        #else
            listeningContent
                .onChange(of: isEnabled) { _ in
                    updateConfiguration()
                }
                .onChange(of: presentationPolicy) { _ in
                    updateConfiguration()
                }
                .onChange(of: scenePhase) { phase in
                    if phase == .active {
                        presentation.sceneDidBecomeActive(checksOnActivation: checksOnActivation)
                    }
                }
        #endif
    }

    private func updateConfiguration() {
        presentation.update(
            isEnabled: isEnabled, presentationPolicy: presentationPolicy, configurationHandler: configurationHandler)
    }
}

extension View {
    /// Configures OnLaunch when the view appears and presents notices using the SDK's SwiftUI interface.
    ///
    /// Fetched messages wait until presentation is allowed. Revoking permission does not dismiss a visible notice.
    /// Message actions, blocking behavior, and dismissal tracking remain owned by OnLaunch.
    ///
    /// - Parameters:
    ///   - isEnabled: Whether this modifier may configure the client, check for messages, and present new notices.
    ///     Use `false` for isolated test or screenshot launches. Disabling an already configured modifier does not
    ///     unconfigure the shared client, cancel in-flight requests, or dismiss an existing notice.
    ///   - presentationPolicy: Whether new notices appear automatically or wait while another app presentation owns
    ///     the interface. Keep the policy deferred through the other presentation's dismissal animation. Fetching can
    ///     continue while deferred.
    ///   - isPresented: An output binding that remains `true` from presentation until the sheet's dismissal completes.
    ///     Use it to defer the app's other presentations. Changing this binding does not dismiss a notice.
    ///   - checksOnActivation: Whether to check on appearance in an active scene and on subsequent scene activations.
    ///     Set this to `false` to call ``OnLaunch/check()`` from your app's lifecycle after configuration.
    ///   - configurationHandler: Options applied when the shared client is first configured. Automatic checks on
    ///     configuration are disabled so that this modifier or the app's lifecycle can trigger them explicitly.
    public func configureOnLaunch(
        isEnabled: Bool = true,
        presentationPolicy: OnLaunch.PresentationPolicy = .automatic,
        isPresented: Binding<Bool> = .constant(false),
        checksOnActivation: Bool = true,
        _ configurationHandler: @escaping OnLaunch.ConfigurationHandler
    ) -> some View {
        modifier(
            OnLaunchModifier(
                isEnabled: isEnabled, presentationPolicy: presentationPolicy, isPresented: isPresented,
                checksOnActivation: checksOnActivation, configurationHandler: configurationHandler))
    }
}
