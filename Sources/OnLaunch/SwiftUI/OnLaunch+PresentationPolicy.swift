extension OnLaunch {
    /// Controls when the SwiftUI integration may present a new notice, independently of message fetching.
    public enum PresentationPolicy: Equatable, Sendable {
        /// Presents pending notices as soon as the SwiftUI host is available.
        case automatic

        /// Retains pending notices until the policy becomes automatic, without dismissing a visible notice.
        case deferred
    }
}
