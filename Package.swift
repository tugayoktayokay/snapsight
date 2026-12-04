// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SnapSight",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "SnapSightCore", targets: ["SnapSightCore"]),
        .executable(name: "SnapSight", targets: ["SnapSightApp"])
    ],
    targets: [
        .target(
            name: "SnapSightCore",
            path: "Sources/SnapSightCore",
            linkerSettings: [
                .linkedFramework("Vision"),
                .linkedFramework("CoreImage"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("AppKit")
            ]
        ),
        .executableTarget(
            name: "SnapSightApp",
            dependencies: ["SnapSightCore"],
            path: "Sources/SnapSightApp",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("Carbon"),
                .linkedFramework("Vision"),
                .linkedFramework("CoreImage"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(
            name: "SnapSightCoreTests",
            dependencies: ["SnapSightCore"],
            path: "Tests/SnapSightCoreTests"
        )
    ]
)
