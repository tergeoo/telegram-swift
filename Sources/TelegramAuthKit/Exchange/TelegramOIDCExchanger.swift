import Foundation

/// Backend token-exchange step, implemented by the **host app**.
///
/// `TelegramAuthKit` deliberately performs no networking of its own: it does not
/// know about your `APIClient`, base URLs, retry policy, or auth headers. After
/// ``TelegramAuthService/start()`` yields a ``TelegramAuthResult``, the host app
/// exchanges it for tokens using its own HTTP stack by conforming to this
/// protocol.
///
/// A typical implementation `POST`s `{ code, code_verifier, state, redirect_uri }`
/// to your backend's Telegram exchange endpoint and decodes the response into a
/// ``TokenPair``.
public protocol TelegramOIDCExchanger: Sendable {
    /// Exchange the authorize result for a token pair.
    ///
    /// - Parameters:
    ///   - code: Authorization code from Telegram.
    ///   - codeVerifier: PKCE verifier matching the original challenge.
    ///   - state: CSRF state value (already verified by the package).
    ///   - redirectURI: The exact redirect URI used in the authorize request;
    ///     replay it verbatim, otherwise the backend rejects the mismatch.
    func exchange(
        code: String,
        codeVerifier: String,
        state: String,
        redirectURI: String
    ) async throws -> TokenPair
}

public extension TelegramOIDCExchanger {
    /// Convenience overload that unpacks a ``TelegramAuthResult``.
    func exchange(_ result: TelegramAuthResult) async throws -> TokenPair {
        try await exchange(
            code: result.code,
            codeVerifier: result.codeVerifier,
            state: result.state,
            redirectURI: result.redirectURI
        )
    }
}
