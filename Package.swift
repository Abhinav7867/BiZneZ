// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BiZneZ",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/CoreOffice/CoreXLSX.git", from: "0.14.2")
    ],
    targets: [
        .executableTarget(
            name: "BiZneZ",
            dependencies: [
                .product(name: "CoreXLSX", package: "CoreXLSX")
            ],
            path: "Sources/BiZneZ",
            resources: [
                .process("Resources")
            ]
        )
    ]
)
