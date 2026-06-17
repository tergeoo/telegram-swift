import Foundation

/// Errors surfaced by ``TelegramAuthService``.
public enum TelegramAuthError: Error, LocalizedError {
    /// `clientId` in the supplied ``TelegramOIDCConfig`` was empty.
    case missingClientId
    /// `redirectURI` in the supplied ``TelegramOIDCConfig`` was empty or invalid.
    case invalidRedirectURI
    /// Failed to build the authorize URL from the configured parameters.
    case invalidAuthorizeURL
    /// The underlying `ASWebAuthenticationSession` reported a failure.
    case sessionFailed(Error)
    /// The user dismissed the web authentication sheet.
    case userCancelled
    /// Telegram did not return an authorization `code`.
    case missingCode
    /// The returned `state` did not match the one we sent (possible CSRF).
    case stateMismatch

    public var errorDescription: String? {
        switch self {
        case .missingClientId:
            return "Telegram OIDC client_id is not configured"
        case .invalidRedirectURI:
            return "Telegram OIDC redirect_uri is empty or invalid"
        case .invalidAuthorizeURL:
            return "Failed to build the Telegram authorize URL"
        case .sessionFailed(let err):
            return "Could not open Telegram: \(err.localizedDescription)"
        case .userCancelled:
            return "Sign-in cancelled"
        case .missingCode:
            return "Telegram did not return an authorization code"
        case .stateMismatch:
            return "State mismatch — please try again"
        }
    }
}
