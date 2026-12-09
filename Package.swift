// swift-tools-version:5.9
// For editing in Xcode. The app itself is built by scripts/build.sh, which also
// packages GaugeWidgets as the app's widget extension.
import PackageDescription

let package = Package(
    name: "Quokka",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "Shared",
            path: "Sources/Shared"
        ),
        .executableTarget(
            name: "Quokka",
            dependencies: ["Shared"],
            path: "Sources/Quokka"
        ),
        .executableTarget(
            name: "GaugeWidgets",
            dependencies: ["Shared"],
            path: "Sources/GaugeWidgets"
        ),
    ]
)
