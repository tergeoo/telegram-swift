import Foundation

/// A pair of access/refresh tokens returned by the backend token exchange.
///
/// JSON keys match the common `{ "access_token": ..., "refresh_token": ... }`
/// envelope. Storing these tokens (Keychain, etc.) is the host app's
/// responsibility — this package never persists them.
public struct TokenPair: Codable, Sendable, Equatable {
    public let accessToken: String
    public let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
    }

    public init(accessToken: String, refreshToken: String) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
    }
}
