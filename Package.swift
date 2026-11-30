// swift-tools-version:6.2
import PackageDescription

// Each file must import every module it uses, so a file reads (and compiles) on its own.
let strictImports: [SwiftSetting] = [.enableUpcomingFeature("MemberImportVisibility")]

let package = Package(
    name: "MagicPics",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "MagicPics", swiftSettings: strictImports),
        .testTarget(name: "MagicPicsTests", dependencies: ["MagicPics"], swiftSettings: strictImports),
    ]
)
