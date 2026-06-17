// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TelegramAuthKit",
    platforms: [
        .iOS(.v17),
        // The library targets iOS. macOS is listed only so `swift build` /
        // `swift test` work from the Mac CLI: the iOS-only ASWebAuthenticationSession
        // code is guarded out, and a v11 floor gives CryptoKit's SHA256 (10.15+).
        .macOS(.v11)
    ],
    products: [
        .library(
            name: "TelegramAuthKit",
            targets: ["TelegramAuthKit"]
        )
    ],
    targets: [
        .target(
            name: "TelegramAuthKit"
        ),
        .testTarget(
            name: "TelegramAuthKitTests",
            dependencies: ["TelegramAuthKit"]
        )
    ]
)
