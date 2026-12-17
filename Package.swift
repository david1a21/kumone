// swift-tools-version: 6.2
import Foundation
import PackageDescription

// Command Line Tools (no Xcode) ship Testing.framework outside the default
// search paths. Opt in with KUMONE_CLT_TESTING=1 to wire it up so `swift test`
// works there; leave it unset with Xcode (and in CI), where these flags are
// unnecessary.
//
// After a full .build wipe on a CLT-only machine, `swift test` needs a
// two-phase dance (SPM's derived runner compiles without these settings, so
// its canImport(Testing) fails and it silently runs 0 tests; but exposing the
// swiftmodule during the test-target compile kills the framework autolink
// and the link fails with undefined Testing symbols):
//   1. Build once (KUMONE_CLT_TESTING=1 swift build --build-tests) with NO
//      Testing.swiftmodule symlink present, so the test objects compile
//      against the framework (autolink intact).
//   2. ln -sfn "$CLT/Frameworks/Testing.framework/Versions/A/Modules/\
//      Testing.swiftmodule" .build/arm64-apple-macosx/debug/Modules/ ,
//      rm -rf .build/arm64-apple-macosx/debug/KumonePackageTests.derived ,
//      then KUMONE_CLT_TESTING=1 swift test — the runner regenerates with
//      Testing visible while the cached test objects keep their autolink
//      records.
let cltDeveloperDir = "/Library/Developer/CommandLineTools/Library/Developer"
let cltHasTesting = ProcessInfo.processInfo.environment["KUMONE_CLT_TESTING"] == "1"
let cltTestingSwiftSettings: [SwiftSetting] = cltHasTesting
    ? [.unsafeFlags(["-F", cltDeveloperDir + "/Frameworks"])]
    : []
let cltTestingLinkerSettings: [LinkerSetting] = cltHasTesting
    ? [.unsafeFlags([
        "-F", cltDeveloperDir + "/Frameworks",
        "-Xlinker", "-rpath", "-Xlinker", cltDeveloperDir + "/Frameworks",
        "-Xlinker", "-rpath", "-Xlinker", cltDeveloperDir + "/usr/lib",
    ])]
    : []

// A test bundle links every library it exercises, so `KumoneCoreTests` inherits
// KumoneCore's Sparkle dependency and dyld seeks `@rpath/Sparkle.framework`.
// SwiftPM puts the framework in the build directory itself but gives test
// bundles an rpath only to `PackageFrameworks/`, so the bundle died in dlopen
// before a single test ran. One rpath up from Contents/MacOS reaches the
// products directory; `@loader_path` keeps it relative to wherever the build
// landed. Only the test targets need this — the app gets its own rpath from
// `Scripts/build-app.sh`, and `KumoneLauncher` declares one for the bundled
// framework.
let testBundleFrameworkRPath: [LinkerSetting] = [
    .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@loader_path/../../../"])
]

let package = Package(
    name: "Kumone",
    defaultLocalization: "zh-Hans",
    // macOS 12 compatibility fork. AutoMix's MLX stem separator is excluded:
    // mlx-swift and its prebuilt Metal resource chain target newer macOS.
    platforms: [.macOS("12.0"), .iOS("16.0")],
    products: [
        .executable(name: "Kumone", targets: ["KumoneLauncher"]),
        .library(name: "KumoneCore", targets: ["KumoneCore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.9.5"),
    ],
    targets: [
        .target(
            name: "KumoneCore",
            dependencies: [
                .product(name: "Sparkle", package: "Sparkle", condition: .when(platforms: [.macOS])),
                "KumoneObjC",
                "KumoneAudioDSP",
            ],
            path: "Sources/Kumone",
            // App Intents needs newer macOS availability annotations than the
            // legacy fork currently carries; Siri integration is disabled.
            exclude: ["Resources", "Intents"],
            swiftSettings: [
                .swiftLanguageMode(.v5),
            ]
        ),
        // Objective-C exception catching for the playback engine (macOS, and
        // iOS when AutoMix is on): AVFAudio reports some failures as
        // NSExceptions Swift cannot catch.
        .target(
            name: "KumoneObjC",
            path: "Sources/KumoneObjC"
        ),
        // Lock-free parameter exchange between SwiftUI and the iOS real-time
        // audio tap. C11 atomics back-deploy to iOS 16 without another package.
        .target(
            name: "KumoneAudioDSP",
            path: "Sources/KumoneAudioDSP",
            publicHeadersPath: "include"
        ),
        .executableTarget(
            name: "KumoneLauncher",
            dependencies: [
                "KumoneCore",
                .product(name: "Sparkle", package: "Sparkle", condition: .when(platforms: [.macOS])),
            ],
            path: "Sources/KumoneLauncher",
            exclude: ["KumoneAppShortcuts.swift"],
            swiftSettings: [
                .swiftLanguageMode(.v5),
            ],
            linkerSettings: [
                // Sparkle.framework is embedded in Contents/Frameworks by Scripts/build-app.sh.
                .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"]),
            ]
        ),
        .testTarget(
            name: "KumoneCoreTests",
            dependencies: [
                "KumoneCore",
                "KumoneAudioDSP",
                "KumoneObjC",
            ],
            path: "Tests/KumoneCoreTests",
            resources: [.copy("Fixtures")],
            swiftSettings: [
                .swiftLanguageMode(.v5),
            ] + cltTestingSwiftSettings,
            linkerSettings: cltTestingLinkerSettings + testBundleFrameworkRPath
        ),
    ]
)
