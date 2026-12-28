// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NaveSenal",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "NaveCore"),
        .executableTarget(name: "NaveSenal", dependencies: ["NaveCore"]),
        .executableTarget(name: "Comprobar", dependencies: ["NaveCore"]),
    ],
    swiftLanguageModes: [.v5]
)
