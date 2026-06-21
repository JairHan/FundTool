// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Fond",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Fond", targets: ["Fond"])
    ],
    targets: [
        .executableTarget(
            name: "Fond",
            path: "Sources/Fond"
        )
    ]
)
