import SwiftUI
import UniformTypeIdentifiers

/// 658 备份恢复演练：只读完整性自检。
/// 选一个本地备份 ZIP → 解到临时目录 → 定位数据目录 →
/// BackupIntegrity.validate 核清单与逐文件 SHA-256 → 删临时目录。
/// 全程不恢复、不覆盖、不写入任何现有数据。
@MainActor
struct BackupSelfCheckView: View {
    @State private var importing = false
    @State private var busy = false
    @State private var result = ""
    @State private var passed: Bool?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("备份完整性自检").font(KanyuV6.Typography.pageTitle)
                    .accessibilityAddTraits(.isHeader)
                Text("选一个以前导出的备份 ZIP，只校验清单与每个文件的 SHA-256，确认它将来能恢复。自检不恢复、不覆盖、不改动现有档案。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                Button {
                    importing = true
                } label: {
                    Label("选择备份 ZIP 自检", systemImage: "checkmark.shield")
                }.buttonStyle(KyPrimaryButton())
                    .disabled(busy)
                    .accessibilityIdentifier("backupCheck.pick")
                if busy { ProgressView("正在校验").accessibilityLabel("正在校验备份") }
                if !result.isEmpty {
                    Text(result)
                        .font(.callout)
                        .foregroundStyle(passed == true ? Ky.jade
                                         : passed == false ? Ky.cinnabar : Ky.sub)
                        .kyCard()
                        .accessibilityLabel(result)
                }
                Text("口径：新备份带 manifest.json 清单（schema 2）与逐文件 SHA-256；无清单的旧备份只能确认含可恢复数据文件，无法逐文件验真，会明示。")
                    .font(.caption).foregroundStyle(Ky.sub)
            }.padding(16).padding(.bottom, 60)
        }
        .background(Ky.bg)
        .navigationTitle("备份自检").navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.zip]) { outcome in
            switch outcome {
            case .success(let url): check(url)
            case .failure(let error):
                passed = false
                result = "无法打开所选文件：\(error.localizedDescription)"
            }
        }
    }

    private func check(_ url: URL) {
        busy = true
        result = ""; passed = nil
        Task { @MainActor in
            defer { busy = false }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            var extracted: URL?
            defer { if let extracted { try? FileManager.default.removeItem(at: extracted) } }
            do {
                let dir = try BackupExportArchive.extract(
                    from: url, in: FileManager.default.temporaryDirectory)
                extracted = dir
                let payload = try BackupExportArchive.payloadDirectory(in: dir)
                if let manifest = try BackupIntegrity.validate(in: payload) {
                    let total = manifest.files.reduce(0) { $0 + $1.byteCount }
                    passed = true
                    result = "自检通过：清单 schema \(manifest.schemaVersion)，"
                        + "\(manifest.files.count) 个文件逐个 SHA-256 一致，"
                        + "共 \(ByteCountFormatter.string(fromByteCount: Int64(total), countStyle: .file))，"
                        + "备份生成于 \(manifest.createdAt.formatted(date: .abbreviated, time: .shortened))。"
                        + "未恢复、未改动现有数据。"
                } else {
                    passed = nil
                    result = "旧版备份（无清单）：含可恢复数据文件，但无法逐文件验真。"
                        + "建议用当前版本重新导出一份带清单的备份。未恢复、未改动现有数据。"
                }
            } catch {
                passed = false
                result = "自检未通过：\(error.localizedDescription)。"
                    + "这份备份不要用于恢复；现有数据未改动。"
            }
        }
    }
}
