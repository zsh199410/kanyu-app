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
    /// 659 自检历史（只存时刻/结论/文件数，不存文件名与路径），封顶 5。
    struct CheckRecord: Codable, Equatable, Identifiable {
        let date: Date
        let passed: Bool
        let fileCount: Int
        var id: Date { date }
        static func appending(_ record: CheckRecord, to history: [CheckRecord],
                              limit: Int = 5) -> [CheckRecord] {
            Array(([record] + history).prefix(limit))
        }
    }
    @AppStorage("kanyu.backupCheck.history") private var historyRaw = ""
    private var history: [CheckRecord] {
        (try? JSONDecoder().decode([CheckRecord].self,
                                   from: Data(historyRaw.utf8))) ?? []
    }
    /// 距上次自检通过的天数（纯函数）；从未通过返回 nil。
    nonisolated static func daysSinceLastPass(history: [CheckRecord],
                                              now: Date = Date()) -> Int? {
        guard let last = history.first(where: { $0.passed }) else { return nil }
        return max(0, Calendar.current.dateComponents(
            [.day], from: last.date, to: now).day ?? 0)
    }
    /// 660 备份文件命名规范检查（纯函数，只提示不判通过与否）：
    /// 本 App 导出命名为 Kanyu-Backup-<日期>-<UUID>.zip；改过名不影响
    /// 内容校验，但提醒将来辨认。返回提示文案，合规返回空串。
    nonisolated static func namingNote(fileName: String) -> String {
        let name = fileName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard name.lowercased().hasSuffix(".zip") else {
            return "命名提示：文件名不是 .zip 结尾，与本 App 导出命名（Kanyu-Backup-日期-UUID.zip）不一致；内容校验不受影响。"
        }
        guard name.hasPrefix("Kanyu-Backup-") else {
            return "命名提示：文件名不是本 App 的 Kanyu-Backup- 开头，可能改过名或来自其他来源；内容校验不受影响。"
        }
        let stem = String(name.dropFirst("Kanyu-Backup-".count).dropLast(4))
        let hasDate = stem.contains { $0.isNumber }
        let tail = stem.split(separator: "-").suffix(5).joined(separator: "-")
        let hasUUID = UUID(uuidString: tail) != nil
        if hasDate && hasUUID { return "" }
        return "命名提示：文件名缺少日期或完整 UUID 尾段，与本 App 导出命名不完全一致；内容校验不受影响。"
    }

    /// 661 自检历史汇总（纯函数）：通过次数/总次数文案；无记录返回空串。
    nonisolated static func historySummaryText(history: [CheckRecord]) -> String {
        guard !history.isEmpty else { return "" }
        let passed = history.filter(\.passed).count
        return "最近 \(history.count) 次自检通过 \(passed) 次"
            + (passed < history.count
               ? "；未通过的备份不要用于恢复，重新导出后再自检。" : "。")
    }
    /// 661 自检记录导出文本（纯函数）：只含时刻/结论/文件数，
    /// 不含文件名与路径（历史本就不存）。
    nonisolated static func historyExportText(history: [CheckRecord]) -> String {
        var lines = ["三术合参备份自检记录",
                     "只含时刻、结论与文件数，不含文件名与路径。"]
        for record in history {
            lines.append("\(record.date.formatted(date: .abbreviated, time: .shortened)) · "
                         + (record.passed ? "通过" : "未通过")
                         + (record.fileCount > 0 ? " · \(record.fileCount) 个文件" : ""))
        }
        return lines.joined(separator: "\n")
    }

    /// 662 最近连续通过次数（纯函数）：从最新一条往回数，
    /// 遇未通过即停；无记录或最新未通过为 0。
    nonisolated static func consecutivePasses(
        history: [CheckRecord]) -> Int {
        var streak = 0
        for record in history {
            guard record.passed else { break }
            streak += 1
        }
        return streak
    }

    private func recordCheck(passed: Bool, fileCount: Int) {
        let entry = CheckRecord(date: Date(), passed: passed, fileCount: fileCount)
        if let data = try? JSONEncoder().encode(
            CheckRecord.appending(entry, to: history)) {
            historyRaw = String(decoding: data, as: UTF8.self)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                Text("备份完整性自检".scriptConverted).font(KanyuV6.Typography.pageTitle)
                    .accessibilityAddTraits(.isHeader)
                Text("选一个以前导出的备份 ZIP，只校验清单与每个文件的 SHA-256，确认它将来能恢复。自检不恢复、不覆盖、不改动现有档案。".scriptConverted)
                    .font(.footnote).foregroundStyle(Ky.sub)
                Button {
                    importing = true
                } label: {
                    Label("选择备份 ZIP 自检".scriptConverted, systemImage: "checkmark.shield")
                }.buttonStyle(KyPrimaryButton())
                    .disabled(busy)
                    .accessibilityIdentifier("backupCheck.pick")
                if busy {
                    HStack(spacing: KanyuV6.Metric.rowGap) {
                        ProgressView()
                        Text("正在逐个校验文件…".scriptConverted).font(KanyuV6.Typography.rowDetail)
                            .foregroundStyle(Ky.sub)
                    }.accessibilityElement(children: .combine)
                        .accessibilityLabel("正在校验备份".scriptConverted)
                }
                if !result.isEmpty {
                    Text(result.scriptConverted)
                        .font(.callout)
                        .foregroundStyle(passed == true ? Ky.jade
                                         : passed == false ? Ky.cinnabar : Ky.sub)
                        .kyCard()
                        .accessibilityLabel(result.scriptConverted)
                }
                Text("口径：新备份带 manifest.json 清单（schema 2）与逐文件 SHA-256；无清单的旧备份只能确认含可恢复数据文件，无法逐文件验真，会明示。".scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
                if let days = Self.daysSinceLastPass(history: history) {
                    Text(days == 0 ? "今天已有备份通过自检。".scriptConverted
                         : "距上次备份自检通过已 \(days) 天。档案有大改动后建议重新导出并自检。".scriptConverted)
                        .font(.caption)
                        .foregroundStyle(days >= 30 ? Ky.cinnabar : Ky.sub)
                } else {
                    Text("还没有备份通过过自检。导出一份备份后回来校验，确认将来能恢复。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.cinnabar)
                }
                if !history.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("最近自检记录".scriptConverted).font(.caption).foregroundStyle(Ky.sub)
                        ForEach(history) { record in
                            Text(("\(record.date.formatted(date: .abbreviated, time: .shortened)) · "
                                 + (record.passed ? "通过" : "未通过")
                                 + (record.fileCount > 0 ? " · \(record.fileCount) 个文件" : "")).scriptConverted)
                                .font(.caption).foregroundStyle(Ky.sub)
                        }
                        Text(Self.historySummaryText(history: history).scriptConverted)
                            .font(.caption).foregroundStyle(Ky.sub)
                            .accessibilityIdentifier("backupCheck.summary")
                        if Self.consecutivePasses(history: history) > 1 {
                            Text("最近连续通过 \(Self.consecutivePasses(history: history)) 次。".scriptConverted)
                                .font(.caption).foregroundStyle(Ky.sub)
                                .accessibilityIdentifier("backupCheck.streak")
                        }
                        HStack(spacing: 12) {
                            ShareLink(item: Self.historyExportText(history: history)) {
                                Label("导出自检记录".scriptConverted, systemImage: "square.and.arrow.up")
                                    .font(.caption).frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                            }.accessibilityIdentifier("backupCheck.exportHistory")
                            Button("清除自检记录".scriptConverted) { historyRaw = "" }
                                .buttonStyle(.borderless).font(.caption).frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                        }
                    }
                }
            }.padding(KanyuV6.Metric.pageInset).padding(.bottom, 60)
        }
        .background(Ky.bg)
        .navigationTitle("备份自检".scriptConverted).navigationBarTitleDisplayMode(.inline)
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
            let naming = Self.namingNote(fileName: url.lastPathComponent)
            do {
                let dir = try BackupExportArchive.extract(
                    from: url, in: FileManager.default.temporaryDirectory)
                extracted = dir
                let payload = try BackupExportArchive.payloadDirectory(in: dir)
                if let manifest = try BackupIntegrity.validate(in: payload) {
                    let total = manifest.files.reduce(0) { $0 + $1.byteCount }
                    passed = true
                    recordCheck(passed: true, fileCount: manifest.files.count)
                    result = ["自检通过：清单 schema \(manifest.schemaVersion)，",
                              "\(manifest.files.count) 个文件逐个 SHA-256 一致，",
                              "共 \(ByteCountFormatter.string(fromByteCount: Int64(total), countStyle: .file))，",
                              "备份生成于 \(manifest.createdAt.formatted(date: .abbreviated, time: .shortened))。",
                              "未恢复、未改动现有数据。", naming].joined()
                } else {
                    passed = nil
                    result = "旧版备份（无清单）：含可恢复数据文件，但无法逐文件验真。"
                        + "建议用当前版本重新导出一份带清单的备份。未恢复、未改动现有数据。" + naming
                }
            } catch {
                passed = false
                recordCheck(passed: false, fileCount: 0)
                result = "自检未通过：\(error.localizedDescription)。"
                    + "这份备份不要用于恢复；现有数据未改动。"
            }
        }
    }
}
