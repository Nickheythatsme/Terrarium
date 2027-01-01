// swift-tools-version: 5.10
import PackageDescription
let package = Package(name: "Terrarium", platforms: [.macOS(.v14)], targets: [
    .target(name: "Village"),
    .executableTarget(name: "Terrarium", dependencies: ["Village"], resources: [.copy("Sounds")]),
    .executableTarget(name: "VillageTests", dependencies: ["Village"], path: "Tests/VillageTests")
])
