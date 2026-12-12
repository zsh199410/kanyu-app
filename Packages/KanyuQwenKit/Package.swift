// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "KanyuQwenKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "KanyuQwenKit", targets: ["KanyuQwenKit"])],
    dependencies: [
        .package(url: "https://github.com/ml-explore/mlx-swift-lm", revision: "3b339ad6e3b3f44c8121ecff5131c7fd55e075e6", traits: []),
        .package(url: "https://github.com/ml-explore/mlx-swift", exact: "0.32.3"),
        .package(url: "https://github.com/huggingface/swift-transformers", revision: "b38443e44d93eca770f2eb68e2a4d0fa100f9aa2")
    ],
    targets: [
        .target(name: "KanyuQwenKit", dependencies: [
            .product(name: "MLX", package: "mlx-swift"),
            .product(name: "MLXLLM", package: "mlx-swift-lm"),
            .product(name: "MLXLMCommon", package: "mlx-swift-lm"),
            .product(name: "Tokenizers", package: "swift-transformers")
        ]),
        .testTarget(name: "KanyuQwenKitTests", dependencies: ["KanyuQwenKit"])
    ],
    swiftLanguageModes: [.v5]
)
