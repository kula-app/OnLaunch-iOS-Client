import Foundation

/// Errors describing invalid configuration or unsuccessful message requests.
public enum OnLaunchError: LocalizedError {
    /// The configured API base URL could not be parsed. The associated value is the supplied URL string.
    case invalidBaseURL(String)
    /// An operation requires an app identifier that has not been configured.
    case appIdNotConfigured
    /// A message request failed with the supplied HTTP response and optional response body.
    case failedToFetchMessages(response: HTTPURLResponse, data: String?)

    /// A readable description including the invalid URL or HTTP failure details when available.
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
