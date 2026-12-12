// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "KanyuPalaceEvidenceKit", platforms: [.iOS(.v17), .macOS(.v14)], products: [.library(name: "KanyuZiweiEvidence", targets: ["KanyuZiweiEvidence"]), .library(name: "KanyuQimenEvidence", targets: ["KanyuQimenEvidence"])], targets: [.target(name: "KanyuZiweiEvidence"), .target(name: "KanyuQimenEvidence"), .testTarget(name: "PalaceEvidenceTests", dependencies: ["KanyuZiweiEvidence", "KanyuQimenEvidence"])])
