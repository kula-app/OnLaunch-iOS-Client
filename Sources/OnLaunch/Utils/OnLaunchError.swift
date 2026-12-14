import Foundation

/// Errors raised while configuring the client or fetching messages.
public enum OnLaunchError: LocalizedError {
    /// The configured base URL could not be parsed.
    case invalidBaseURL(String)
    /// An action requires an App Store ID that has not been configured.
    case appIdNotConfigured
    /// The service returned an unsuccessful HTTP response and an optional response body.
    case failedToFetchMessages(response: HTTPURLResponse, data: String?)

    /// A description of the configuration or request failure.
    public var errorDescription: String? {
        switch self {
        case .invalidBaseURL(let url):
            return "The provided base URL '\(url)' is not valid"
        case .appIdNotConfigured:
            return "You must configure an app ID"
        case .failedToFetchMessages(let response, let data):
            return "Failed to fetch messages, reason: \(response.statusCode) \(data ?? "")"
        }
    }
}
