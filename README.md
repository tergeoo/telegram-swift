# TelegramAuthKit

A small, dependency-free Swift package that runs the **Telegram OIDC authorize
flow** on iOS via `ASWebAuthenticationSession`, with PKCE (RFC 7636) and CSRF
`state` verification. It hands you back `{ code, codeVerifier, state, redirectURI }`
and lets *your* networking layer perform the token exchange.

- iOS 17+, Swift 5.9+, no external dependencies (CryptoKit + AuthenticationServices only).
- Fully decoupled: no `APIClient`, no `AuthManager`, no Keychain, no `Info.plist` reads.
- You inject configuration; you implement the token exchange; you own token storage.

## Installation

Swift Package Manager — add to your `Package.swift`:

```swift
.package(url: "https://github.com/tergeoo/telegram-swift.git", from: "1.0.0")
```

Then add `"TelegramAuthKit"` to your target's dependencies. In Xcode:
**File → Add Package Dependencies…** and paste the URL above.

## Usage

### 1. Build the config

`TelegramOIDCConfig` carries everything the package needs — nothing is read from
the environment or `Info.plist`. Resolve the `redirectURI` for the backend stand
you are talking to (dev vs prod) yourself, e.g. derive it from your API base URL.

```swift
import TelegramAuthKit

let config = TelegramOIDCConfig(
    clientId: "8449232001",                                  // Telegram bot id (== OIDC client_id; not a secret)
    redirectURI: apiBaseURL                                  // current backend stand
        .appendingPathComponent("api/v1/auth/telegram/mobile-redirect")
        .absoluteString,
    callbackScheme: "sxodimuz"                               // must be in your Info.plist CFBundleURLTypes
)
```

### 2. Run the authorize flow

```swift
let service = TelegramAuthService(config: config)
let result = try await service.start()   // presents ASWebAuthenticationSession
// result: TelegramAuthResult { code, codeVerifier, state, redirectURI }
```

### 3. Exchange the code for tokens (your networking)

The package does **no** networking. Implement `TelegramOIDCExchanger` with your
own HTTP stack:

```swift
struct APIExchanger: TelegramOIDCExchanger {
    func exchange(
        code: String,
        codeVerifier: String,
        state: String,
        redirectURI: String
    ) async throws -> TokenPair {
        // POST { code, code_verifier, state, redirect_uri } to your backend
        // and decode the { access_token, refresh_token } response.
        try await APIClient.shared.exchangeTelegram(
            code: code, codeVerifier: codeVerifier, state: state, redirectURI: redirectURI
        )
    }
}

let tokens: TokenPair = try await APIExchanger().exchange(result)
// or, in one call:
let tokens = try await service.exchange(using: APIExchanger())
```

## ⚠️ redirect_uri must match the backend whitelist (dev vs prod)

The `redirectURI` you pass in `TelegramOIDCConfig` **must** appear in the target
backend stand's `TELEGRAM_OIDC_MOBILE_REDIRECT_URI` whitelist. The dev and prod
stands keep **separate** whitelists, so sending a **prod** redirect to the **dev**
backend (or vice-versa) makes the token exchange return **HTTP 401**. Always
resolve the redirect for the *current* backend stand — do not hardcode one
environment. The same URI must also be registered with BotFather.

## Token storage is your responsibility

This package never persists tokens. After you receive a `TokenPair`, store it
securely yourself — use **Keychain Services**, not `UserDefaults`. Refresh,
revocation, and logout are likewise the host app's concern.

## Platform note (building on macOS)

`TelegramAuthService` depends on `ASWebAuthenticationSession`/`UIKit` and is
therefore compiled **only** for iOS (guarded by
`#if canImport(AuthenticationServices) && os(iOS)`). `PKCE`, `TokenPair`,
`TelegramAuthResult`, `TelegramAuthError`, `TelegramOIDCConfig`, and the
`TelegramOIDCExchanger` protocol are cross-platform, so `swift build` /
`swift test` succeed from the macOS CLI and the PKCE/model tests run there.

## License

MIT © 2026 tergeoo. See [LICENSE](LICENSE).
