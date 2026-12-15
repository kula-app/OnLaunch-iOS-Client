import SwiftUI

struct MessageView: View {
    // MARK: - Environment

    @Environment(\.theme) private var theme: Theme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    // MARK: - State

    let message: Message
    let options: OnLaunch.Options
    let completionHandler: () -> Void

    #if !os(tvOS) && !os(visionOS)
        @State private var presentedLinkUrl: URL?
    #endif
    #if !os(tvOS)
        @State private var shareSheetItems: [Any] = []
    #endif

    // MARK: - View Body

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                Button(
                    action: {
                        dismiss()
                        completionHandler()
                    },
                    label: {
                        Image(systemName: "xmark.circle.fill")
                            .symbolRenderingMode(.palette)
                            .resizable()
                            #if os(macOS)
                                .foregroundStyle(Color(nsColor: .systemGray), Color(nsColor: .controlBackgroundColor))
                            #elseif os(tvOS)
                                .foregroundStyle(Color.gray, Color.gray.opacity(0.2))
                            #else
                                .foregroundStyle(Color(uiColor: .systemGray), Color(uiColor: .systemGray5))
                            #endif
                            .frame(width: 30, height: 30)
                            .padding(7)
                    }
                )
                .opacity(message.isBlocking ? 0.0 : 1.0)
                #if os(tvOS)
                    .disabled(message.isBlocking)
                #endif
            }
            .padding(.leading, 12)
            .padding(.trailing, 5)
            VStack(alignment: .leading, spacing: 0) {
                Text(message.title)
                    .font(theme.title.font)
                    .foregroundColor(theme.title.color)
                    .multilineTextAlignment(.leading)
                ScrollView {
                    Text(message.body)
                        .font(theme.body.font)
                        .foregroundColor(theme.body.color)
                        .multilineTextAlignment(.leading)
                }
                .padding(.vertical, 20)
                #if os(tvOS)
                    .focusable()
                #endif
                actionsView
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 12)
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 12)
        #if os(macOS)
            .frame(width: 480, height: 480)
            .interactiveDismissDisabled()
        #endif
        #if os(tvOS)
            .frame(width: 960, height: 640)
            .interactiveDismissDisabled()
            .onExitCommand {
                guard !message.isBlocking else { return }
                dismiss()
                completionHandler()
            }
        #endif
        #if !os(tvOS) && !os(visionOS)
            .sheet(item: $presentedLinkUrl) { url in
                #if os(macOS)
                    BrowserView(url: url)
                #else
                    SafariView(url: url)
                #endif
            }
        #endif
        #if !os(tvOS)
            .shareSheet(items: $shareSheetItems)
        #endif
    }

    var actionsView: some View {
        VStack(spacing: 12) {
            ForEach(Array(message.actions.enumerated()), id: \.0) { _, action in
                messageView(action: action)
            }
        }
    }

    fileprivate func messageView(action: Action) -> MessageActionView {
        MessageActionView(action: action)
            .dismissAction {
                dismiss()
                completionHandler()
            }
            .openAppInAppStoreAction {
                guard let appStoreId = options.appStoreId,
                    let url = URL(string: "https://apps.apple.com/app/id\(appStoreId)")
                else {
                    return assertionFailure("Failed to create App Store store page url")
                }
                openURL(url) { success in
                    if !success {
                        assertionFailure("Failed to open URL: \(url)")
                    }
                }
            }
            .openLinkAction { link in
                #if os(tvOS)
                    openURL(link.url) { success in
                        if !success {
                            assertionFailure("Failed to open URL: \(link.url)")
                        }
                    }
                #else
                    switch link.target ?? .inAppBrowser {
                    case .inAppBrowser:
                        #if os(visionOS)
                            openURL(link.url) { success in
                                if !success {
                                    assertionFailure("Failed to open URL in system browser: \(link.url)")
                                }
                            }
                        #else
                            presentedLinkUrl = link.url
                        #endif
                    case .shareSheet:
                        shareSheetItems = [link.url]
                    case .systemBrowser:
                        openURL(link.url) { success in
                            if !success {
                                assertionFailure("Failed to open URL in system browser: \(link.url)")
                            }
                        }
                    }
                #endif
            }
    }
}
