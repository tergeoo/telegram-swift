import Foundation
import CryptoKit

/// PKCE helpers per RFC 7636. Produces a verifier and its SHA-256 challenge in
/// base64url **without padding** — the same encoding expected by OIDC providers
/// (and by the SxodimUz web frontend in `lib/telegramOIDC.ts`).
public enum PKCE {
    public struct Pair: Sendable {
        public let verifier: String
        public let challenge: String
    }

    /// 64 random bytes → 86-character base64url verifier, comfortably above the
    /// RFC 7636 minimum of 43 characters.
    public static func generate() -> Pair {
        var bytes = [UInt8](repeating: 0, count: 64)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        let verifier = base64URL(Data(bytes))
        let digest = SHA256.hash(data: Data(verifier.utf8))
        let challenge = base64URL(Data(digest))
        return Pair(verifier: verifier, challenge: challenge)
    }

    /// CSRF `state` value: random bytes encoded as base64url. Default 24 bytes
    /// → 32 characters.
    public static func randomState(byteCount: Int = 24) -> String {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return base64URL(Data(bytes))
    }

    private static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
