import Foundation

enum QwenFailure: LocalizedError {
    case metadata, integrity, busy, unsupported, notInstalled, alreadyInstalled, space, network, prompt, unsafeDirectory
    var errorDescription: String? {
        switch self {
        case .metadata: return "固定版本模型清单不完整或不匹配"
        case .integrity: return "模型文件校验失败"
        case .busy: return "本地模型正在使用"
        case .unsupported: return "当前设备或温度状态不适合运行此试点"
        case .notInstalled: return "尚未安装完整模型"
        case .alreadyInstalled: return "已存在模型目录，如需重装请先删除"
        case .space: return "可用存储空间不足"
        case .network: return "模型仓库访问失败"
        case .prompt: return "盘面输入超过本地试点限制"
        case .unsafeDirectory: return "模型目录结构异常"
        }
    }
}

struct QwenManifest: Codable, Equatable, Sendable {
    static let model = "mlx-community/Qwen3.5-2B-MLX-4bit"
    static let revision = "93760be4f1f69842a46bc13dbdc0f19e291392a3"
    static let weightBytes: Int64 = 1_722_271_785
    static let weightHash = "713fe7e5d3c3965f7106b0d0ee17615f7869c23c8d327996df8c1196fbcf07d5"
    static let maxBytes: Int64 = 2_500_000_000
    static let required: Set<String> = ["config.json", "chat_template.jinja", "model.safetensors",
        "model.safetensors.index.json", "tokenizer.json", "tokenizer_config.json",
        "preprocessor_config.json", "processor_config.json", "video_preprocessor_config.json", "vocab.json"]
    static let optional: Set<String> = ["README.md", ".gitattributes"]
    static let receiptName = "kanyu-model-receipt.json"
    struct Entry: Codable, Equatable, Sendable {
        let name: String
        let size: Int64
        let algorithm: String
        let digest: String
    }
    let modelID: String
    let commit: String
    let files: [Entry]
    var totalBytes: Int64 { files.reduce(0) { $0 + $1.size } }
    static func hex(_ s: String, _ count: Int) -> Bool {
        s.utf8.count == count && s.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
    }
    func validate() throws {
        guard modelID == Self.model, commit == Self.revision,
              files.count == Self.required.count, Set(files.map(\.name)) == Self.required,
              files.allSatisfy({ $0.size > 0 && $0.size <= Self.maxBytes &&
                  (($0.algorithm == "sha256" && Self.hex($0.digest, 64)) ||
                   ($0.algorithm == "git-sha1" && Self.hex($0.digest, 40))) }),
              totalBytes <= Self.maxBytes,
              let w = files.first(where: { $0.name == "model.safetensors" }),
              w.size == Self.weightBytes, w.algorithm == "sha256", w.digest == Self.weightHash
        else { throw QwenFailure.metadata }
    }

    static func parse(_ data: Data) throws -> Self {
        guard data.count <= 2_000_000 else { throw QwenFailure.metadata }
        struct Metadata: Decodable {
            struct Row: Decodable {
                struct LFS: Decodable { let size: Int64; let sha256: String }
                let rfilename: String
                let size: Int64?
                let blobId: String?
                let lfs: LFS?
            }
            let id: String?
            let modelId: String?
            let sha: String
            let siblings: [Row]
        }
        let m = try JSONDecoder().decode(Metadata.self, from: data)
        guard (m.id == Self.model || m.modelId == Self.model), m.sha == Self.revision else { throw QwenFailure.metadata }
        var entries: [Entry] = []
        var seen = Set<String>()
        for row in m.siblings {
            guard (required.contains(row.rfilename) || optional.contains(row.rfilename)),
                  seen.insert(row.rfilename).inserted else { throw QwenFailure.metadata }
            if optional.contains(row.rfilename) { continue }
            guard let size = row.size, size > 0, size <= Self.maxBytes else { throw QwenFailure.metadata }
            if let lfs = row.lfs {
                guard lfs.size == size else { throw QwenFailure.metadata }
                entries.append(.init(name: row.rfilename, size: size, algorithm: "sha256", digest: lfs.sha256))
            } else if let digest = row.blobId {
                entries.append(.init(name: row.rfilename, size: size, algorithm: "git-sha1", digest: digest))
            } else { throw QwenFailure.metadata }
        }
        let manifest = Self(modelID: Self.model, commit: Self.revision, files: entries.sorted { $0.name < $1.name })
        try manifest.validate()
        return manifest
    }
}
