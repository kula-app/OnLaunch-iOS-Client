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

    @State private var presentedLinkUrl: URL?
    @State private var shareSheetItems: [Any] = []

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
                            #else
                                .foregroundStyle(Color(uiColor: .systemGray), Color(uiColor: .systemGray5))
                            #endif
                            .frame(width: 30, height: 30)
                            .padding(7)
                    }
                )
                .opacity(message.isBlocking ? 0.0 : 1.0)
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
        .sheet(item: $presentedLinkUrl) { url in
            #if os(macOS)
                BrowserView(url: url)
            #else
                SafariView(url: url)
            #endif
        }
        .shareSheet(items: $shareSheetItems)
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
                switch link.target ?? .inAppBrowser {
                case .inAppBrowser:
                    presentedLinkUrl = link.url
                case .shareSheet:
                    shareSheetItems = [link.url]
                case .systemBrowser:
                    openURL(link.url) { success in
                        if !success {
                            assertionFailure("Failed to open URL in system browser: \(link.url)")
                        }
                    }
                }
            }
    }
}
