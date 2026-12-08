// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Markview",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Markview",
            path: "Sources/Markview"
        )
    ]
)
