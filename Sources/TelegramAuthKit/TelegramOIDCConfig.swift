import Foundation

/// Configuration for the Telegram OIDC flow.
///
/// The host app constructs this and passes it to ``TelegramAuthService``. The
/// package performs **no** environment, `Info.plist`, or backend-host lookups —
/// every value below is supplied by the caller.
public struct TelegramOIDCConfig: Sendable {
    /// Telegram bot id, which doubles as the OIDC `client_id`. This is **not** a
    /// secret: it is visible in the public authorize URL and in web bundles.
    public let clientId: String

    /// Fully-resolved HTTPS redirect URI (typically your backend's
    /// `/api/v1/auth/telegram/mobile-redirect` mirror).
    ///
    /// - Important: This value **must** be present in the target backend stand's
    ///   `TELEGRAM_OIDC_MOBILE_REDIRECT_URI` whitelist. The dev and prod stands
    ///   maintain **separate** whitelists, so a prod redirect sent to the dev
    ///   backend (or vice-versa) makes the token exchange fail with **HTTP 401**.
    ///   The same URI must also be registered with BotFather. Resolve the
    ///   correct value for the *current* backend stand before constructing the
    ///   config (e.g. derive it from your `APIClient.baseURL`).
    public let redirectURI: String

    /// Custom URL scheme that `ASWebAuthenticationSession` waits for in the
    /// callback URL. Must be registered in the host app's `Info.plist`
    /// (`CFBundleURLTypes`).
    public let callbackScheme: String

    public init(clientId: String, redirectURI: String, callbackScheme: String) {
        self.clientId = clientId
        self.redirectURI = redirectURI
        self.callbackScheme = callbackScheme
    }
}
