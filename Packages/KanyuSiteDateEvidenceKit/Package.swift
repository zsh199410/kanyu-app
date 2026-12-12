// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "KanyuSiteDateEvidenceKit", platforms: [.iOS(.v17), .macOS(.v14)], products: [.library(name: "KanyuSiteDateEvidenceKit", targets: ["KanyuSiteDateEvidenceKit"])], targets: [.target(name: "KanyuSiteDateEvidenceKit"), .testTarget(name: "KanyuSiteDateEvidenceKitTests", dependencies: ["KanyuSiteDateEvidenceKit"])])
