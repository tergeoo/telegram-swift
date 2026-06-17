import Testing
import Foundation
import CryptoKit
@testable import TelegramAuthKit

@Suite("PKCE")
struct PKCETests {
    @Test("Verifier and challenge are non-empty and distinct")
    func generateProducesPair() {
        let pair = PKCE.generate()
        #expect(!pair.verifier.isEmpty)
        #expect(!pair.challenge.isEmpty)
        #expect(pair.verifier != pair.challenge)
    }

    @Test("Verifier length satisfies RFC 7636 (43...128)")
    func verifierLengthInRange() {
        let pair = PKCE.generate()
        // 64 raw bytes → 86 base64url characters.
        #expect(pair.verifier.count >= 43)
        #expect(pair.verifier.count <= 128)
        #expect(pair.verifier.count == 86)
    }

    @Test("Verifier and challenge are base64url with no padding")
    func base64URLAlphabetOnly() {
        let pair = PKCE.generate()
        let allowed = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")
        #expect(pair.verifier.allSatisfy { allowed.contains($0) })
        #expect(pair.challenge.allSatisfy { allowed.contains($0) })
        #expect(!pair.verifier.contains("="))
        #expect(!pair.challenge.contains("="))
        #expect(!pair.verifier.contains("+"))
        #expect(!pair.verifier.contains("/"))
    }

    @Test("Challenge equals base64url(SHA256(verifier)) per RFC 7636")
    func challengeMatchesSHA256OfVerifier() {
        let pair = PKCE.generate()
        let digest = SHA256.hash(data: Data(pair.verifier.utf8))
        let expected = Data(digest).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        #expect(pair.challenge == expected)
        // SHA-256 → 32 bytes → 43 base64url characters (no padding).
        #expect(pair.challenge.count == 43)
    }

    @Test("Successive generations produce unique verifiers")
    func generateIsRandom() {
        let a = PKCE.generate()
        let b = PKCE.generate()
        #expect(a.verifier != b.verifier)
        #expect(a.challenge != b.challenge)
    }
}

@Suite("State")
struct StateTests {
    @Test("Default state has expected base64url length")
    func defaultStateLength() {
        // 24 random bytes → 32 base64url characters (no padding).
        let state = PKCE.randomState()
        #expect(state.count == 32)
        #expect(!state.isEmpty)
    }

    @Test("State byte count drives length", arguments: [
        (byteCount: 12, expected: 16),
        (byteCount: 24, expected: 32),
        (byteCount: 30, expected: 40),
        (byteCount: 48, expected: 64),
    ])
    func stateLengthForByteCount(byteCount: Int, expected: Int) {
        let state = PKCE.randomState(byteCount: byteCount)
        #expect(state.count == expected)
    }

    @Test("State uses base64url alphabet, no padding")
    func stateAlphabet() {
        let allowed = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")
        let state = PKCE.randomState()
        #expect(state.allSatisfy { allowed.contains($0) })
        #expect(!state.contains("="))
    }

    @Test("Successive states are unique")
    func stateIsRandom() {
        #expect(PKCE.randomState() != PKCE.randomState())
    }
}

@Suite("Models")
struct ModelTests {
    @Test("TokenPair decodes snake_case JSON")
    func tokenPairDecodes() throws {
        let json = Data(#"{"access_token":"a.b.c","refresh_token":"r.e.f"}"#.utf8)
        let pair = try JSONDecoder().decode(TokenPair.self, from: json)
        #expect(pair.accessToken == "a.b.c")
        #expect(pair.refreshToken == "r.e.f")
    }

    @Test("TelegramAuthResult preserves its fields")
    func authResultFields() {
        let result = TelegramAuthResult(
            code: "code123",
            codeVerifier: "ver456",
            state: "st789",
            redirectURI: "https://dev.example.com/redirect"
        )
        #expect(result.code == "code123")
        #expect(result.codeVerifier == "ver456")
        #expect(result.state == "st789")
        #expect(result.redirectURI == "https://dev.example.com/redirect")
    }
}
