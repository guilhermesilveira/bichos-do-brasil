// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "CapivaraMobius",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "CapivaraMobius",
            path: "Sources/CapivaraMobius"
        ),
        .testTarget(
            name: "CapivaraMobiusTests",
            dependencies: ["CapivaraMobius"]
        ),
    ]
)
