import Foundation

// Preserve the existing public conformance without allowing implicit retroactive conformances.
// swift-format-ignore: AvoidRetroactiveConformances
extension URL: @retroactive Identifiable {
    /// Uses the URL itself as its presentation identity.
    public var id: URL {
        self
    }
}
