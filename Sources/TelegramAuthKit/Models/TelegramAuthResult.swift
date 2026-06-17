import Foundation

/// Outcome of a successful authorize step.
///
/// `start()` returns this after the user authorizes in Telegram and the `state`
/// CSRF check passes. The host app then hands these fields to its
/// ``TelegramOIDCExchanger`` to obtain a ``TokenPair``.
public struct TelegramAuthResult: Sendable, Equatable {
    /// Authorization code returned by Telegram.
    public let code: String

    /// PKCE verifier matching the challenge sent in the authorize request.
    public let codeVerifier: String

    /// The CSRF `state` value that round-tripped through Telegram.
    public let state: String

    /// The exact `redirect_uri` used in the authorize request. It **must** be
    /// replayed verbatim in the token exchange, otherwise Telegram rejects the
    /// authorize↔token mismatch.
    public let redirectURI: String

    public init(code: String, codeVerifier: String, state: String, redirectURI: String) {
        self.code = code
        self.codeVerifier = codeVerifier
        self.state = state
        self.redirectURI = redirectURI
    }
}
