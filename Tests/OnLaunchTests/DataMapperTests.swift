import XCTest

@testable import OnLaunch

final class DataMapperTests: XCTestCase {
    #if os(visionOS)
        func testBrowserLinksUseTheSystemBrowserOnVisionOS() throws {
            for target in ["IN_APP_BROWSER", "SYSTEM_BROWSER", nil] {
                let link = ApiActionLinkDto(
                    link: "https://example.com",
                    target: target.flatMap { ApiActionLinkDto.Target(rawValue: $0) }
                )
                let dto = ApiActionDto(actionType: .link, title: "Website", link: link)

                let action = DataMapper.mapActionDto(dto)

                guard case .link(let link) = action?.kind else {
                    return XCTFail("Expected browser links to remain available")
                }
                XCTAssertEqual(link.url.absoluteString, "https://example.com")
                XCTAssertEqual(link.target, .systemBrowser)
            }
        }
    #endif

    func testMessageKeepsOnlyActionsSupportedByThePlatform() throws {
        let data = Data(
            """
            {
                "id": 1, "blocking": false, "title": "Notice", "body": "Message body",
                "actions": [
                    {"actionType": "DISMISS", "title": "Dismiss"},
                    {"actionType": "OPEN_APP_IN_APP_STORE", "title": "App Store"},
                    {"actionType": "LINK", "title": "System link", "link": {
                        "link": "example-app://details", "target": "SYSTEM_BROWSER"
                    }},
                    {"actionType": "LINK", "title": "Browser", "link": {
                        "link": "https://example.com", "target": "IN_APP_BROWSER"
                    }},
                    {"actionType": "LINK", "title": "Share", "link": {
                        "link": "https://example.com", "target": "SHARE_SHEET"
                    }},
                    {"actionType": "LINK", "title": "Default browser", "link": {
                        "link": "https://example.com"
                    }}
                ]
            }
            """.utf8)
        let dto = try JSONDecoder().decode(ApiMessageDto.self, from: data)

        let message = DataMapper.mapMessageDto(dto)

        #if os(tvOS)
            XCTAssertEqual(message.actions.map(\.title), ["Dismiss", "App Store", "System link"])
        #else
            XCTAssertEqual(
                message.actions.map(\.title),
                ["Dismiss", "App Store", "System link", "Browser", "Share", "Default browser"]
            )
        #endif
        guard case .link(let link) = message.actions[2].kind else {
            return XCTFail("Expected the system URL action to remain available")
        }
        XCTAssertEqual(link.url.absoluteString, "example-app://details")
        XCTAssertEqual(link.target, .systemBrowser)
    }
}
