import Combine
import SwiftUI
import os.log

#if os(macOS)
    import AppKit
#else
    import UIKit
#endif

/// Fetches remote messages and presents them in the configured host interface.
@MainActor
public class OnLaunch: NSObject {
    // MARK: - Types

    /// Options used to control the behaviour of OnLaunch
    public class Options {
        /// Base URL where the OnLaunch API is hosted at.
        public var baseURL = "https://api.onlaunch.app/api/"

        /// Public key used to authenticate with the API
        public var publicKey: String?

        /// Flag indicating if the client should automatically perform the check after configuration
        ///
        /// If this is set to `false` you need to manually call `OnLaunch.check()`.
        public var shouldCheckOnConfigure = true

        #if os(macOS)
            /// View controller used to present OnLaunch messages as AppKit sheets.
            public weak var hostViewController: NSViewController?
        #else
            /// Scene used to host the OnLaunch UI
            public weak var hostScene: UIScene?

            /// View controller used to host the OnLaunch UI
            public weak var hostViewController: UIViewController?
        #endif

        /// Custom theme used by the UI
        public var theme = Theme.standard

        /// Internal flag used to indicate that the SwiftUI host system is used
        var isSwiftUIHost = false

        /// Bundle identifier used by server-side rules.
        ///
        /// If not defined, it will fallback to `Bundle.main.bundleIdentifier`
        public var bundleId: String?

        /// Version of the build that identifies an iteration of the bundle.
        ///
        /// If not defined, it will fallback to the `CFBundleVersion` defined in `Info.plist`
        public var bundleVersion: String?

        /// Release or version number of the bundle.
        ///
        /// If not defined, it will fallback to the `CFBundleShortVersionString` defined in `Info.plist`
        public var releaseVersion: String?

        /// ID of the app in the App Store
        ///
        /// If not defined, opening the app's App Store page triggers a non-crashing assertion
        public var appStoreId: Int?
    }

    /// Closure used to modify the given options instance
    public typealias ConfigurationHandler = (Options) -> Void

    // MARK: - Public Static API

    /// Initializes and configures OnLaunch
    ///
    /// This method should only be called once from your `AppDelegate` or `SceneDelegate`
    @discardableResult public static func configure(_ configurationHandler: ConfigurationHandler) -> OnLaunch {
        if let client = OnLaunch.shared {
            os_log("OnLaunch is already configured, ignoring additional call", log: .onlaunch, type: .info)
            return client
        }
        do {
            let options = Options()
            configurationHandler(options)

            let client = try OnLaunch(options: options)
            try client.configure()
            shared = client

            if options.shouldCheckOnConfigure {
                check()
            }

            return client
        } catch {
            preconditionFailure("Failed to configure OnLaunch: \(error.localizedDescription)")
        }
    }

    /// Triggers the OnLaunch client to fetch messages from the remote and conditionally present them on the configured
    /// host user interface
    ///
    /// Before calling this method, make sure that `OnLaunch.configure` has been called. If you are using the SwiftUI
    /// view modifier this will be done when the scene becomes active.
    public static func check() {
        guard let client = OnLaunch.shared else {
            return assertionFailure("OnLaunch failed to check for messages, because it is not configured yet.")
        }
        client.check()
    }

    // MARK: - Internal Static State

    static var shared: OnLaunch?

    // MARK: - Internal State

    /// Options as defined by the library user
    var options: Options

    /// Instance used to store data
    let storage: LocalStorage

    /// The `URLSession` used to send API requests
    let session: URLSession

    /// URL used as the reference for all API calls, e.g. `https://api.onlaunch.app/api`
    private let baseURL: URL

    /// A `FIFO` queue of messages to present
    private var messageQueue: [Message] = []

    /// The message which is currently presented
    var currentMessage = CurrentValueSubject<Message?, Never>(nil)

    /// Distinguishes queue presentations, including repeated presentations of the same blocking message.
    private(set) var swiftUIPresentationID: UUID?

    /// Completion handler used by the SwiftUI implementation
    private var swiftUIDismissCompletionHandler: () -> Void = {}

    // MARK: - Internal Initializer

    init(
        options: Options,
        storage: LocalStorage = LocalStorage(),
        session: URLSession = URLSession(configuration: .ephemeral)
    ) throws {
        self.options = options
        guard let baseURL = URL(string: options.baseURL) else {
            throw OnLaunchError.invalidBaseURL(options.baseURL)
        }
        self.baseURL = baseURL
        self.storage = storage
        self.session = session
        super.init()
    }

    // MARK: - Internal Methods

    /// Builds the SDK UI with a host-owned dismissal request, separate from queue completion.
    func swiftUIContainerViewFor(message: Message, completionHandler: @escaping () -> Void) -> some View {
        containerViewFor(message: message, completionHandler: completionHandler)
    }

    /// Advances only the matching presentation after SwiftUI has finished dismissing its sheet.
    func completeSwiftUIPresentation(id: UUID) {
        guard swiftUIPresentationID == id else { return }
        swiftUIPresentationID = nil
        let completionHandler = swiftUIDismissCompletionHandler
        swiftUIDismissCompletionHandler = {}
        completionHandler()
    }

    /// Creates the fully configured message view for the given `message`
    private func containerViewFor(message: Message, completionHandler: @escaping () -> Void) -> some View {
        MessageView(
            message: message,
            options: options,
            completionHandler: completionHandler
        )
        .environment(\.theme, options.theme)
    }

    // MARK: - Private Methods

    /// Configures the client, i.e. registers for global notifications in the `NotificationCenter`
    private func configure() throws {
        /// noop
    }

    /// Performs a check with the remote and reacts accordingly.
    private func check() {
        os_log("Checking for messages...", log: .onlaunch, type: .info)

        // Create the authorized request
        var request = URLRequest(
            url:
                baseURL
                .appendingPathComponent("v0.2")
                .appendingPathComponent("messages"))
        request.setValue(options.publicKey, forHTTPHeaderField: "X-API-Key")

        #if os(macOS)
            let platformName = "macOS"
            let version = ProcessInfo.processInfo.operatingSystemVersion
            let platformVersion = "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
        #else
            let platformName = UIDevice.current.systemName
            let platformVersion = UIDevice.current.systemVersion
        #endif

        // Set the request context for server-side rule evaluation
        let locale = Locale.autoupdatingCurrent
        #if os(visionOS)
            let languageCode = locale.language.languageCode?.identifier
            let regionCode = locale.region?.identifier
        #else
            let languageCode = locale.languageCode
            let regionCode = locale.regionCode
        #endif
        let context = RequestContext(
            bundleId: options.bundleId ?? Bundle.main.bundleIdentifier,
            bundleVersion: options.bundleVersion ?? Bundle.main.infoDictionary?["CFBundleVersion"] as? String,
            locale: locale.identifier,
            localeLanguageCode: languageCode,
            localeRegionCode: regionCode,
            platformName: platformName,
            platformVersion: platformVersion,
            releaseVersion: options.releaseVersion ?? Bundle.main.infoDictionary?["CFBundleShortVersionString"]
                as? String
        )
        context.applyTo(request: &request)

        // Send the message
        requestMessages(request: request)
    }

    private func requestMessages(request: URLRequest) {
        Task {
            do {
                os_log("Sending HTTP request to '%@'", log: .onlaunch, type: .debug, request.url?.description ?? "nil")
                let (data, response) = try await self.session.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse else {
                    preconditionFailure("Expected HTTPURLResponse from URLSession, got: \(response)")
                }
                guard httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 else {
                    throw OnLaunchError.failedToFetchMessages(
                        response: httpResponse, data: String(decoding: data, as: UTF8.self))
                }
                let decoder = JSONDecoder()
                let messages = try decoder.decode(ApiMessagesResponseDto.self, from: data)
                os_log("Fetched %i messages", log: .onlaunch, type: .debug, messages.count)
                await MainActor.run {
                    self.process(messageDtos: messages)
                }
            } catch {
                os_log(
                    "Failed to check for OnLaunch messages, reason: %@", log: .onlaunch, type: .error,
                    error.localizedDescription)
                os_log("Error: %@", log: .onlaunch, type: .error, (error as NSError).debugDescription)
            }
        }
    }

    private func process(messageDtos: ApiMessagesResponseDto) {
        os_log("Processing %i messages", log: .onlaunch, type: .debug, messageDtos.count)
        let messages = DataMapper.mapMessageDtos(messageDtos)
        let filteredMessages = messages.filter { message in
            // Only include messages which are blocking or have not already been presented
            message.isBlocking || !storage.isMessageMarkedAsPresented(id: message.id)
        }
        os_log("%i messages need to be presented", log: .onlaunch, type: .debug, filteredMessages.count)
        messageQueue = filteredMessages
        processMessageQueue()
    }

    private func processMessageQueue() {
        os_log("Processing message queue with %i messages", log: .onlaunch, type: .debug, messageQueue.count)
        // If a message is already presented, that means the queue is already being processed
        guard currentMessage.value == nil else {
            os_log("Current message is not nil, ignoring call to process message queue", log: .onlaunch, type: .debug)
            return
        }
        // Take the first message in the queue
        guard let message = messageQueue.first else {
            os_log("No more messages to process", log: .onlaunch, type: .debug)
            return
        }
        os_log("Moved message with id %i from queue to current message", log: .onlaunch, type: .debug, message.id)
        messageQueue.remove(at: 0)
        // Publish identity before the message so every SwiftUI host captures the same queue presentation.
        swiftUIPresentationID = options.isSwiftUIHost ? UUID() : nil
        currentMessage.send(message)

        present(message: message) { message in
            os_log("Completed presenting message %i", log: .onlaunch, type: .debug, message.id)
            self.currentMessage.send(nil)
            self.storage.markMessageAsPresented(id: message.id)
            self.processMessageQueue()
        }
    }

    private func present(message: Message, completionHandler: @escaping (Message) -> Void) {
        os_log("Presenting message with id %i", log: .onlaunch, type: .debug, message.id)
        // Check if the SwiftUI host system is used
        if options.isSwiftUIHost {
            swiftUIDismissCompletionHandler = {
                completionHandler(message)
            }
            return
        }

        presentInHost(message: message, completionHandler: completionHandler)
    }

    #if os(macOS)
        private func presentInHost(message: Message, completionHandler: @escaping (Message) -> Void) {
            guard let host = options.hostViewController else {
                assertionFailure("Host view controller is not configured in 'OnLaunch.configure { ... }'")
                return
            }
            let hostingController = NSHostingController(rootView: AnyView(EmptyView()))
            hostingController.rootView = AnyView(
                containerViewFor(message: message) { [weak host, weak hostingController] in
                    if let hostingController {
                        host?.dismiss(hostingController)
                    }
                    completionHandler(message)
                }
            )
            host.presentAsSheet(hostingController)
        }
    #else
        private func presentInHost(message: Message, completionHandler: @escaping (Message) -> Void) {
            // Otherwise present the view controller as usual using UIKit modal presentation
            let hostingController = UIHostingController(
                rootView: containerViewFor(
                    message: message,
                    completionHandler: {
                        completionHandler(message)
                    }))
            hostingController.isModalInPresentation = true

            // Find the view controller used to present the OnLaunch UI
            let presentingViewController: UIViewController
            if let scene = options.hostScene {
                os_log(
                    "Configured to use host scene: %@",
                    log: .onlaunch, type: .debug,
                    scene.description)
                guard let windowScene = scene as? UIWindowScene else {
                    assertionFailure("Hosting scene is not an UIWindowScene, can't use it to present the UI")
                    return
                }
                guard let keyViewController = windowScene.keyWindow?.rootViewController else {
                    assertionFailure(
                        "Hosting scene has no key window or root view controller set, can't use it to the present the UI"
                    )
                    return
                }
                presentingViewController = keyViewController
            } else if let configuredHostViewController = options.hostViewController {
                os_log(
                    "Configured to use host view controller: %@",
                    log: .onlaunch, type: .debug,
                    configuredHostViewController.description)
                presentingViewController = configuredHostViewController
            } else {
                assertionFailure(
                    "Host scene or view controller is not configured, did you forget to set it in 'OnLaunch.configure { ... }'?"
                )
                return
            }
            presentingViewController.present(hostingController, animated: true)
        }
    #endif
}
