#if os(macOS)
    import AppKit
    import Combine
    import XCTest

    @testable import OnLaunch

    final class MacOSIntegrationTests: XCTestCase {
        @MainActor
        func testCheckSendsMacOSPlatformHeaders() async throws {
            let name = MessagesURLProtocol.requestNotification
            let receivedRequest = expectation(forNotification: name, object: nil) { notification in
                guard let request = notification.object as? URLRequest else { return false }
                XCTAssertEqual(request.value(forHTTPHeaderField: "X-ONLAUNCH-PLATFORM-NAME"), "macOS")
                let version = ProcessInfo.processInfo.operatingSystemVersion
                XCTAssertEqual(
                    request.value(forHTTPHeaderField: "X-ONLAUNCH-PLATFORM-VERSION"),
                    "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
                )
                return true
            }
            let client = try makeClient(isSwiftUIHost: true)
            OnLaunch.shared = client
            defer { OnLaunch.shared = nil }

            OnLaunch.check()

            await fulfillment(of: [receivedRequest], timeout: 5)
        }

        @MainActor
        func testSwiftUIHostPublishesMessageWithoutPresentingAppKitSheet() async throws {
            let host = NSViewController()
            host.view = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: 480))
            let client = try makeClient(isSwiftUIHost: true)
            client.options.hostViewController = host
            OnLaunch.shared = client
            defer { OnLaunch.shared = nil }
            let receivedMessage = expectation(description: "Message published for SwiftUI")
            let subscription = client.currentMessage.compactMap { $0 }.sink { message in
                XCTAssertEqual(message.title, "macOS message")
                receivedMessage.fulfill()
            }
            defer { subscription.cancel() }

            OnLaunch.check()

            await fulfillment(of: [receivedMessage], timeout: 5)
            XCTAssertTrue(host.presentedViewControllers?.isEmpty ?? true)
            XCTAssertNotNil(client.currentMessage.value)
        }

        @MainActor
        func testAppKitHostPresentsMessageAsSheet() async throws {
            let host = NSViewController()
            host.view = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: 480))
            let window = NSWindow(contentViewController: host)
            window.orderFront(nil)
            defer { window.orderOut(nil) }
            let client = try makeClient(isSwiftUIHost: false)
            client.options.hostViewController = host
            OnLaunch.shared = client
            defer { OnLaunch.shared = nil }
            let receivedMessage = expectation(description: "Message received")
            let subscription = client.currentMessage.compactMap { $0 }.sink { _ in
                receivedMessage.fulfill()
            }
            defer { subscription.cancel() }

            OnLaunch.check()

            await fulfillment(of: [receivedMessage], timeout: 5)
            let sheet = try XCTUnwrap(host.presentedViewControllers?.first)
            XCTAssertTrue(window.attachedSheet?.contentViewController === sheet)
            host.dismiss(sheet)
        }

        @MainActor
        private func makeClient(isSwiftUIHost: Bool) throws -> OnLaunch {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.protocolClasses = [MessagesURLProtocol.self]
            let options = OnLaunch.Options()
            options.isSwiftUIHost = isSwiftUIHost
            return try OnLaunch(options: options, session: URLSession(configuration: configuration))
        }
    }

    private final class MessagesURLProtocol: URLProtocol, @unchecked Sendable {
        static let requestNotification = Notification.Name("MacOSIntegrationTests.request")

        override static func canInit(with _: URLRequest) -> Bool { true }
        override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

        override func startLoading() {
            NotificationCenter.default.post(name: Self.requestNotification, object: request)
            guard let url = request.url,
                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
            else { return }
            let data = Data(
                """
                [{"id":1,"blocking":true,"title":"macOS message","body":"Message body","actions":[]}]
                """.utf8)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        }

        override func stopLoading() {}
    }
#endif
