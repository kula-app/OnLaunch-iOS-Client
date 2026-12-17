import Combine
import SwiftUI

/// Retains fetched messages while the app owns presentation and acknowledges only completed dismissals.
@MainActor
final class SwiftUIPresentation: ObservableObject {
    @Published var presentedMessage: Message?
    @Published private(set) var isPresented = false

    private var client: OnLaunch?
    private var subscription: AnyCancellable?
    private var pendingMessage: Message?
    private var presentedPresentationID: UUID?
    private var isEnabled = false
    private var presentationPolicy: OnLaunch.PresentationPolicy = .deferred
    private let checkForMessages: @MainActor () -> Void

    init(checkForMessages: @escaping @MainActor () -> Void = OnLaunch.check) {
        self.checkForMessages = checkForMessages
    }

    func update(
        isEnabled: Bool, presentationPolicy: OnLaunch.PresentationPolicy,
        configurationHandler: OnLaunch.ConfigurationHandler
    ) {
        self.isEnabled = isEnabled
        self.presentationPolicy = presentationPolicy
        guard isEnabled else { return }
        if client == nil {
            let client = OnLaunch.configure { options in
                configurationHandler(options)
                options.isSwiftUIHost = true
                options.shouldCheckOnConfigure = false
            }
            // Explicit app-owned configuration can precede attachment of the SwiftUI host.
            client.options.isSwiftUIHost = true
            self.client = client
            subscription = client.currentMessage.sink { [weak self] message in
                self?.pendingMessage = message
                self?.presentPendingMessage()
            }
        }
        presentPendingMessage()
    }

    func sceneDidBecomeActive(checksOnActivation: Bool) {
        guard isEnabled, checksOnActivation else { return }
        checkForMessages()
    }

    @ViewBuilder
    func messageView(for message: Message) -> some View {
        if let client {
            client.swiftUIContainerViewFor(message: message, completionHandler: requestDismissal)
                .interactiveDismissDisabled(message.isBlocking)
        }
    }

    func requestDismissal() {
        presentedMessage = nil
    }

    func didDismiss() {
        guard isPresented, let presentationID = presentedPresentationID else { return }
        presentedMessage = nil
        presentedPresentationID = nil
        isPresented = false
        // Another window may already have advanced the queue. Complete only this sheet's presentation,
        // then catch up with the latest pending message if its completion was stale.
        client?.completeSwiftUIPresentation(id: presentationID)
        presentPendingMessage()
    }

    private func presentPendingMessage() {
        guard isEnabled, presentationPolicy == .automatic, !isPresented, let pendingMessage else { return }
        guard let presentationID = client?.swiftUIPresentationID else { return }
        presentedPresentationID = presentationID
        isPresented = true
        presentedMessage = pendingMessage
    }
}
