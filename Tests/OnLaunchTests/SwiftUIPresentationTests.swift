import Combine
import XCTest

@testable import OnLaunch

final class SwiftUIPresentationTests: XCTestCase {
    @MainActor
    func testDisabledIntegrationDoesNotConfigureOrCheck() {
        XCTAssertNil(OnLaunch.shared)
        defer { OnLaunch.shared = nil }
        var configured = false
        var checks = 0
        let presentation = SwiftUIPresentation(checkForMessages: { checks += 1 })

        presentation.update(isEnabled: false, presentationPolicy: .automatic) { _ in configured = true }
        presentation.sceneDidBecomeActive(checksOnActivation: true)

        XCTAssertFalse(configured)
        XCTAssertNil(OnLaunch.shared)
        XCTAssertEqual(checks, 0)
    }

    @MainActor
    func testAutomaticChecksCanBeDisabled() {
        defer { OnLaunch.shared = nil }
        var checks = 0
        let presentation = SwiftUIPresentation(checkForMessages: { checks += 1 })
        presentation.update(isEnabled: true, presentationPolicy: .automatic) { _ in }

        presentation.sceneDidBecomeActive(checksOnActivation: false)
        XCTAssertEqual(checks, 0)
        presentation.sceneDidBecomeActive(checksOnActivation: true)
        XCTAssertEqual(checks, 1)
    }

    @MainActor
    func testDeferredMessagePresentsWhenAllowedWithoutAnotherRequest() async throws {
        let fixture = try SwiftUIPresentationFixture()
        defer { fixture.cleanup() }
        let presentation = SwiftUIPresentation()
        presentation.update(isEnabled: true, presentationPolicy: .deferred) { _ in }
        try await fetchMessage(client: fixture.client)

        XCTAssertNil(presentation.presentedMessage)
        XCTAssertFalse(presentation.isPresented)
        XCTAssertFalse(fixture.storage.isMessageMarkedAsPresented(id: 900001))

        presentation.update(isEnabled: true, presentationPolicy: .automatic) { _ in }

        XCTAssertEqual(presentation.presentedMessage?.id, 900001)
        XCTAssertTrue(presentation.isPresented)
    }

    @MainActor
    func testRevokingPermissionDoesNotDismissVisibleMessage() async throws {
        let fixture = try SwiftUIPresentationFixture()
        defer { fixture.cleanup() }
        let presentation = SwiftUIPresentation()
        presentation.update(isEnabled: true, presentationPolicy: .automatic) { _ in }
        try await fetchMessage(client: fixture.client)

        presentation.update(isEnabled: true, presentationPolicy: .deferred) { _ in }

        XCTAssertEqual(presentation.presentedMessage?.id, 900001)
        XCTAssertTrue(presentation.isPresented)
        XCTAssertFalse(fixture.storage.isMessageMarkedAsPresented(id: 900001))
    }

    @MainActor
    func testDismissalWaitsForSheetToFinishBeforeAdvancingQueue() async throws {
        let fixture = try SwiftUIPresentationFixture()
        defer { fixture.cleanup() }
        let presentation = SwiftUIPresentation()
        presentation.update(isEnabled: true, presentationPolicy: .automatic) { _ in }
        try await fetchMessage(client: fixture.client)

        presentation.requestDismissal()

        XCTAssertNil(presentation.presentedMessage)
        XCTAssertTrue(presentation.isPresented)
        XCTAssertEqual(fixture.client.currentMessage.value?.id, 900001)
        XCTAssertFalse(fixture.storage.isMessageMarkedAsPresented(id: 900001))

        presentation.didDismiss()

        XCTAssertTrue(fixture.storage.isMessageMarkedAsPresented(id: 900001))
        XCTAssertEqual(presentation.presentedMessage?.id, 900002)
        XCTAssertTrue(presentation.isPresented)
    }

    @MainActor
    func testNextMessageWaitsWhenPermissionChangesDuringDismissal() async throws {
        let fixture = try SwiftUIPresentationFixture()
        defer { fixture.cleanup() }
        let presentation = SwiftUIPresentation()
        presentation.update(isEnabled: true, presentationPolicy: .automatic) { _ in }
        try await fetchMessage(client: fixture.client)
        presentation.requestDismissal()
        presentation.update(isEnabled: true, presentationPolicy: .deferred) { _ in }

        presentation.didDismiss()

        XCTAssertNil(presentation.presentedMessage)
        XCTAssertFalse(presentation.isPresented)
        XCTAssertEqual(fixture.client.currentMessage.value?.id, 900002)
        XCTAssertFalse(fixture.storage.isMessageMarkedAsPresented(id: 900002))

        presentation.update(isEnabled: true, presentationPolicy: .automatic) { _ in }
        XCTAssertEqual(presentation.presentedMessage?.id, 900002)
    }

    @MainActor
    func testInteractiveDismissalCompletesMessageOnce() async throws {
        let fixture = try SwiftUIPresentationFixture()
        defer { fixture.cleanup() }
        let presentation = SwiftUIPresentation()
        presentation.update(isEnabled: true, presentationPolicy: .automatic) { _ in }
        try await fetchMessage(client: fixture.client)
        presentation.presentedMessage = nil

        presentation.didDismiss()

        XCTAssertTrue(fixture.storage.isMessageMarkedAsPresented(id: 900001))
        XCTAssertEqual(presentation.presentedMessage?.id, 900002)
    }

    @MainActor
    func testStaleWindowDismissalDoesNotCompleteNewerMessage() async throws {
        let fixture = try SwiftUIPresentationFixture()
        defer { fixture.cleanup() }
        let firstWindow = SwiftUIPresentation()
        let secondWindow = SwiftUIPresentation()
        firstWindow.update(isEnabled: true, presentationPolicy: .automatic) { _ in }
        secondWindow.update(isEnabled: true, presentationPolicy: .automatic) { _ in }
        try await fetchMessage(client: fixture.client)
        XCTAssertEqual(firstWindow.presentedMessage?.id, 900001)
        XCTAssertEqual(secondWindow.presentedMessage?.id, 900001)

        firstWindow.requestDismissal()
        firstWindow.didDismiss()
        XCTAssertEqual(firstWindow.presentedMessage?.id, 900002)
        XCTAssertEqual(secondWindow.presentedMessage?.id, 900001)

        secondWindow.requestDismissal()
        secondWindow.didDismiss()

        XCTAssertFalse(fixture.storage.isMessageMarkedAsPresented(id: 900002))
        XCTAssertEqual(fixture.client.currentMessage.value?.id, 900002)
        XCTAssertEqual(firstWindow.presentedMessage?.id, 900002)
        XCTAssertEqual(secondWindow.presentedMessage?.id, 900002)
        XCTAssertTrue(secondWindow.isPresented)
    }

    @MainActor
    private func fetchMessage(client: OnLaunch) async throws {
        let receivedMessage = expectation(description: "Message fetched")
        let subscription = client.currentMessage.compactMap { $0 }.prefix(1).sink { _ in
            receivedMessage.fulfill()
        }
        defer { subscription.cancel() }
        OnLaunch.check()
        await fulfillment(of: [receivedMessage], timeout: 5)
        XCTAssertNotNil(client.currentMessage.value)
    }
}

@MainActor
private struct SwiftUIPresentationFixture {
    let client: OnLaunch
    let storage: LocalStorage
    private let defaults: UserDefaults
    private let suiteName = "SwiftUIPresentationTests.\(UUID().uuidString)"

    init() throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        storage = LocalStorage(defaults: defaults)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [SwiftUIMessagesURLProtocol.self]
        client = try OnLaunch(
            options: OnLaunch.Options(), storage: storage, session: URLSession(configuration: configuration))
        OnLaunch.shared = client
    }

    func cleanup() {
        OnLaunch.shared = nil
        client.session.invalidateAndCancel()
        defaults.removePersistentDomain(forName: suiteName)
    }
}

private final class SwiftUIMessagesURLProtocol: URLProtocol, @unchecked Sendable {
    override static func canInit(with _: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url,
            let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
        else { return }
        let data = Data(
            """
            [
                {"id":900001,"blocking":false,"title":"First notice","body":"Welcome","actions":[]},
                {"id":900002,"blocking":true,"title":"Second notice","body":"Maintenance","actions":[]}
            ]
            """.utf8)
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
