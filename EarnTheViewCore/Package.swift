// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "EarnTheViewCore",
    platforms: [.macOS(.v13), .iOS(.v16), .watchOS(.v9)],
    products: [
        .library(name: "EarnTheViewCore", targets: ["EarnTheViewCore"])
    ],
    targets: [
        .target(name: "EarnTheViewCore"),
        .testTarget(
            name: "EarnTheViewCoreTests",
            dependencies: ["EarnTheViewCore"],
            resources: [.copy("Golden")]
        )
    ]
)
