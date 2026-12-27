// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MakoDeck",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "MakoCore", targets: ["MakoCore"]),
        .executable(name: "MakoDeck", targets: ["MakoDeckApp"])
    ],
    targets: [
        .target(
            name: "CRazerUSB",
            path: "Sources/CRazerUSB",
            publicHeadersPath: "include",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("CoreFoundation")
            ]
        ),
        .target(
            name: "MakoCore",
            dependencies: ["CRazerUSB"],
            path: "Sources/MakoCore",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("CoreFoundation"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("AVFoundation")
            ]
        ),
        .executableTarget(
            name: "MakoDeckApp",
            dependencies: ["MakoCore"],
            path: "Sources/MakoDeckApp",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(
            name: "MakoCoreTests",
            dependencies: ["MakoCore"],
            path: "Tests/MakoCoreTests"
        )
    ]
)
