// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LMStudioMonitor",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "LMStudioMonitor",
            path: "Sources/LMStudioMonitor",
            linkerSettings: [
                .linkedFramework("IOKit")
            ]
        )
    ]
)
