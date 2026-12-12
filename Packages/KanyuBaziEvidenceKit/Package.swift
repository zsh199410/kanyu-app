// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KanyuBaziEvidenceKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "KanyuBaziEvidenceKit", targets: ["KanyuBaziEvidenceKit"])],
    targets: [
        .target(name: "KanyuBaziEvidenceKit"),
        .testTarget(name: "KanyuBaziEvidenceKitTests", dependencies: ["KanyuBaziEvidenceKit"])
    ]
)
