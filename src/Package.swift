// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Moonitor",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "moonitorCore", path: "Sources/moonitorCore"),
        .executableTarget(name: "moonitor", dependencies: ["moonitorCore"], path: "Sources/moonitor"),
        .executableTarget(name: "moonitorDiag", dependencies: ["moonitorCore"], path: "Sources/moonitorDiag"),
        .executableTarget(name: "moonitorTests", dependencies: ["moonitorCore"], path: "Tests/moonitorTests")
    ]
)
