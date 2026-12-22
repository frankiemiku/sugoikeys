// swift-tools-version:5.9
// Solo per i test: la logica della tastiera (Core/) si prova con `swift test`, senza iPhone.
import PackageDescription

let package = Package(
    name: "SugoiCore",
    platforms: [.macOS(.v13), .iOS(.v17)],
    targets: [
        .target(name: "SugoiCore", path: "Core"),
        .testTarget(name: "SugoiCoreTests", dependencies: ["SugoiCore"], path: "Test"),
    ]
)
