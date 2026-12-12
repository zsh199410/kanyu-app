// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KanyuPilotKit",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "KanyuPilotKit", targets: ["KanyuPilotKit"])],
    targets: [
        .target(name: "KanyuPilotKit"),
        .testTarget(name: "KanyuPilotKitTests", dependencies: ["KanyuPilotKit"])
    ]
)
