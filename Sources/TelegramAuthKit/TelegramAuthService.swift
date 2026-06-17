import Foundation

#if canImport(AuthenticationServices) && os(iOS)
import AuthenticationServices
import UIKit

/// Orchestrates the Telegram OIDC authorize step.
///
/// Opens `ASWebAuthenticationSession` against `oauth.telegram.org/auth`, captures
/// the `code` + `state` from the callback, verifies `state` (CSRF), and returns a
/// ``TelegramAuthResult`` of `{ code, codeVerifier, state, redirectURI }`.
///
/// The token exchange is **not** done here — hand the result to a host-app
/// ``TelegramOIDCExchanger`` (see ``exchange(using:)``) to obtain a ``TokenPair``.
@MainActor
public final class TelegramAuthService: NSObject, ASWebAuthenticationPresentationContextProviding {
    private let config: TelegramOIDCConfig

    public init(config: TelegramOIDCConfig) {
        self.config = config
    }

    /// Runs the authorize flow and returns the authorization code plus the PKCE
    /// verifier and CSRF state needed for the subsequent token exchange.
    public func start() async throws -> TelegramAuthResult {
        guard !config.clientId.isEmpty else { throw TelegramAuthError.missingClientId }
        let redirectURI = config.redirectURI
        guard !redirectURI.isEmpty else { throw TelegramAuthError.invalidRedirectURI }

        let pkce = PKCE.generate()
        let state = PKCE.randomState()

        guard var components = URLComponents(string: "https://oauth.telegram.org/auth") else {
            throw TelegramAuthError.invalidAuthorizeURL
        }
        components.queryItems = [
            .init(name: "client_id", value: config.clientId),
            .init(name: "redirect_uri", value: redirectURI),
            .init(name: "response_type", value: "code"),
            // `phone` scope is required to link with an existing user by phone
            // number (e.g. someone who first registered via SMS). Without it the
            // backend cannot find the user and would create a duplicate keyed on
            // telegram_id.
            .init(name: "scope", value: "openid profile phone"),
            .init(name: "state", value: state),
            .init(name: "code_challenge", value: pkce.challenge),
            .init(name: "code_challenge_method", value: "S256"),
        ]
        guard let authURL = components.url else { throw TelegramAuthError.invalidAuthorizeURL }

        let callbackURL: URL = try await withCheckedThrowingContinuation { cont in
            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: config.callbackScheme
            ) { url, error in
                if let error = error {
                    let nsErr = error as NSError
                    if nsErr.domain == ASWebAuthenticationSessionError.errorDomain,
                       nsErr.code == ASWebAuthenticationSessionError.canceledLogin.rawValue {
                        cont.resume(throwing: TelegramAuthError.userCancelled)
                    } else {
                        cont.resume(throwing: TelegramAuthError.sessionFailed(error))
                    }
                    return
                }
                guard let url = url else {
                    cont.resume(throwing: TelegramAuthError.missingCode)
                    return
                }
                cont.resume(returning: url)
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            session.start()
        }

        let items = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?.queryItems ?? []
        guard let code = items.first(where: { $0.name == "code" })?.value, !code.isEmpty else {
            throw TelegramAuthError.missingCode
        }
        let returnedState = items.first(where: { $0.name == "state" })?.value ?? ""
        guard returnedState == state else { throw TelegramAuthError.stateMismatch }

        return TelegramAuthResult(
            code: code,
            codeVerifier: pkce.verifier,
            state: state,
            redirectURI: redirectURI
        )
    }

    /// Convenience: run ``start()`` and immediately exchange the result for a
    /// ``TokenPair`` using a host-supplied ``TelegramOIDCExchanger``.
    public func exchange(using exchanger: some TelegramOIDCExchanger) async throws -> TokenPair {
        let result = try await start()
        return try await exchanger.exchange(result)
    }

    public nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        // ASWebAuthenticationSession always invokes this on the main thread, so
        // `assumeIsolated` is safe. Return the first foreground key window.
        MainActor.assumeIsolated {
            let scenes = UIApplication.shared.connectedScenes
            let windowScene = scenes.compactMap { $0 as? UIWindowScene }
                .first { $0.activationState == .foregroundActive }
            return windowScene?.windows.first(where: { $0.isKeyWindow }) ?? UIWindow()
        }
    }
}
#endif
