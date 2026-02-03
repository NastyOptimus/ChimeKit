// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ChimeKitDemo",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "ChimeKitDemo", targets: ["ChimeKitDemo"])
    ],
    targets: [
        .executableTarget(
            name: "ChimeKitDemo",
            path: "ChimeKitDemo",
            swiftSettings: [
                .enableExperimentalFeature("BareSlashRegexLiterals")
            ]
        )
    ]
)
