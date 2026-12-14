import Foundation

// Preserve the existing public conformance without allowing implicit retroactive conformances.
// swift-format-ignore: AvoidRetroactiveConformances
extension URL: @retroactive Identifiable {
    /// Uses the URL itself as its identity when presenting URL-backed content.
    public var id: URL {
        self
    }
}
