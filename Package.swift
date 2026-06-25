// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "WiFive",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "WiFiveCore",
            targets: ["WiFiveCore"]
        ),
        .executable(
            name: "WiFiveApp",
            targets: ["WiFiveApp"]
        )
    ],
    targets: [
        .target(
            name: "WiFiveCore"
        ),
        .executableTarget(
            name: "WiFiveApp",
            dependencies: ["WiFiveCore"],
            exclude: ["Info.plist"],
            linkerSettings: [
                .linkedFramework("CoreWLAN"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(
            name: "WiFiveCoreTests",
            dependencies: ["WiFiveCore"]
        )
    ]
)
