import Foundation

// Preserve the existing public conformance without allowing implicit retroactive conformances.
// swift-format-ignore: AvoidRetroactiveConformances
extension URL: @retroactive Identifiable {
    public var id: URL {
        self
    }
}
