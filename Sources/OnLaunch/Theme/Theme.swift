import SwiftUI

/// Fonts and colors used to present OnLaunch messages.
public struct Theme: Sendable {
    /// Appearance of the message title.
    public struct Title: Sendable {
        /// Font used by the message title
        public var font: Font

        /// Text color of the message title
        public var color: Color
    }

    /// Appearance of the message body.
    public struct Body: Sendable {
        /// Font used by the message body
        public var font: Font

        /// Text color of the message body
        public var color: Color
    }

    /// Appearance of message action buttons.
    public struct Action: Sendable {
        /// Font used for the title of the action buttons
        public var font: Font
    }

    /// Theme configuration of the message title
    public var title: Title

    /// Theme configuration of the message body
    public var body: Body

    /// Theme configuration of the actions
    public var action: Action
}

extension Theme {
    /// Default theme unless something different is configured
    public static let standard = Theme(
        title: .init(
            font: Font.system(size: 34, weight: .bold),
            color: Color(UIColor.label)
        ),
        body: .init(
            font: Font.system(size: 19, weight: .medium),
            color: Color.gray
        ),
        action: .init(
            font: .system(size: 19, weight: .medium)
        )
    )
}
