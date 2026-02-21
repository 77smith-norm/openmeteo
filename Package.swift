// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "openmeteo",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "openmeteo", targets: ["openmeteo"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "openmeteo",
            path: "Sources/openmeteo"
        ),
        .testTarget(
            name: "openmeteotests",
            dependencies: ["openmeteo"],
            path: "Tests/openmeteotests"
        )
    ]
)
