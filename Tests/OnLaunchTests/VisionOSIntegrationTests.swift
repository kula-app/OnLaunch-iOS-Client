#if os(visionOS)
    import UIKit
    import XCTest

    @testable import OnLaunch

    final class VisionOSIntegrationTests: XCTestCase {
        @MainActor
        func testCheckSendsVisionOSPlatformHeaders() async throws {
            let version = UIDevice.current.systemVersion
            let name = VisionOSMessagesURLProtocol.requestNotification
            let receivedRequest = expectation(forNotification: name, object: nil) { notification in
                guard let request = notification.object as? URLRequest else { return false }
                XCTAssertEqual(request.value(forHTTPHeaderField: "X-ONLAUNCH-PLATFORM-NAME"), "visionOS")
                XCTAssertEqual(request.value(forHTTPHeaderField: "X-ONLAUNCH-PLATFORM-VERSION"), version)
                return true
            }
            let configuration = URLSessionConfiguration.ephemeral
            configuration.protocolClasses = [VisionOSMessagesURLProtocol.self]
            let options = OnLaunch.Options()
            options.isSwiftUIHost = true
            let client = try OnLaunch(options: options, session: URLSession(configuration: configuration))
            OnLaunch.shared = client
            defer { OnLaunch.shared = nil }

            OnLaunch.check()

            await fulfillment(of: [receivedRequest], timeout: 5)
        }
    }

    private final class VisionOSMessagesURLProtocol: URLProtocol, @unchecked Sendable {
        static let requestNotification = Notification.Name("VisionOSIntegrationTests.request")

        override static func canInit(with _: URLRequest) -> Bool { true }
        override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

        override func startLoading() {
            NotificationCenter.default.post(name: Self.requestNotification, object: request)
            guard let url = request.url,
                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
            else { return }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data("[]".utf8))
            client?.urlProtocolDidFinishLoading(self)
        }

        override func stopLoading() {}
    }
#endif
