#if os(macOS)
    import SwiftUI
    import WebKit

    struct BrowserView: View {
        @Environment(\.dismiss) private var dismiss
        let url: URL

        var body: some View {
            VStack {
                HStack {
                    Spacer()
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                }
                .padding()
                WebView(url: url)
            }
            .frame(width: 720, height: 560)
        }
    }

    private struct WebView: NSViewRepresentable {
        let url: URL

        func makeNSView(context _: Context) -> WKWebView {
            let view = WKWebView()
            view.load(URLRequest(url: url))
            return view
        }

        func updateNSView(_: WKWebView, context _: Context) {}
    }
#endif
