// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "PassCopy",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "PassCopy", targets: ["PassCopy"]),
        .library(name: "PassCopyCore", targets: ["PassCopyCore"]),
    ],
    targets: [
        .target(
            name: "PassCopyCore",
            linkerSettings: [
                .linkedFramework("Security"),
                .linkedFramework("LocalAuthentication"),
            ]
        ),
        .executableTarget(
            name: "PassCopy",
            dependencies: ["PassCopyCore"],
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .testTarget(name: "PassCopyCoreTests", dependencies: ["PassCopyCore"]),
    ]
)
