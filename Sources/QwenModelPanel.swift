import SwiftUI
import KanyuQwenKit

@MainActor
final class QwenModelState: ObservableObject {
    static let shared = QwenModelState()
    @Published private(set) var installed = false
    @Published private(set) var working = false
    @Published private(set) var done: Int64 = 0
    @Published private(set) var total: Int64 = 0
    @Published private(set) var status = ""
    /// 模型目录实际已占字节；nil 表示尚未统计完成（不冒充 0）。
    @Published private(set) var occupiedBytes: Int64?
    /// 658 可用空间（预检）；nil 表示尚未统计或取不到。
    @Published private(set) var freeBytes: Int64?
    /// 当前推理开始时刻；nil 表示没有经本状态跟踪的推理在跑。
    @Published private(set) var inferenceStartedAt: Date?
    @Published private(set) var lastInferenceSeconds: Double?
    @Published private(set) var cancelRequested = false
    /// 659 推理历史（只存时刻/耗时/输出字数，不存问题与内容），封顶 5。
    struct InferenceRecord: Equatable, Identifiable {
        let date: Date
        let seconds: Double
        let outputChars: Int
        var id: Date { date }
    }
    @Published private(set) var inferenceHistory: [InferenceRecord] = []
    nonisolated static func appendingInference(_ record: InferenceRecord,
                                               to history: [InferenceRecord],
                                               limit: Int = 5) -> [InferenceRecord] {
        Array(([record] + history).prefix(limit))
    }
    /// 661 推理历史汇总（纯函数）：平均耗时与平均输出速度；
    /// 无历史或总耗时为 0 返回 nil，不造数。只算既有三字段。
    nonisolated static func historyStats(
        _ history: [InferenceRecord]) -> (count: Int, averageSeconds: Double,
                                          charsPerSecond: Double)? {
        guard !history.isEmpty else { return nil }
        let totalSeconds = history.reduce(0) { $0 + $1.seconds }
        guard totalSeconds > 0 else { return nil }
        let totalChars = history.reduce(0) { $0 + $1.outputChars }
        return (history.count,
                totalSeconds / Double(history.count),
                Double(totalChars) / totalSeconds)
    }
    func clearInferenceHistory() { inferenceHistory = [] }
    /// 662 推理历史导出文本（纯函数）：只含时刻/耗时/输出字数，
    /// 不含问题与生成内容（历史本就不存）。
    nonisolated static func historyExportText(
        _ history: [InferenceRecord]) -> String {
        var lines = ["三术合参本地推理记录",
                     "只含时刻、耗时与输出字数，不含问题与生成内容。"]
        for record in history {
            lines.append("\(record.date.formatted(date: .abbreviated, time: .shortened)) · "
                         + String(format: "%.1f 秒", record.seconds)
                         + " · 输出 \(record.outputChars) 字")
        }
        return lines.joined(separator: "\n")
    }
    @Published private(set) var quickCheckText = ""
    /// 660 推理队列：正在排队等串行执行的请求数（不含正在跑的）。
    @Published private(set) var waitingCount = 0
    /// 队列状态大白话（纯函数）：空闲/推理中/排队数明示。
    nonisolated static func queueText(inferring: Bool, waiting: Int) -> String {
        if waiting > 0 {
            return "推理串行排队中：前面还有 \(waiting) 个请求，轮到自动开始，不用重复点。"
        }
        return inferring ? "推理中（串行执行，新的请求会排队）" : "空闲"
    }
    var queueStatusText: String {
        Self.queueText(inferring: inferring, waiting: waitingCount)
    }
    private var task: Task<Void, Never>?
    private var inferenceTask: Task<String, Error>?
    private var generation: UUID?
    var available: Bool { installed && !working && QwenEngine.eligibleDevice }
    var inferring: Bool { inferenceStartedAt != nil }

    static func byteText(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
    /// 热状态大白话；serious/critical 与引擎 thermallySafe 拦截口径一致。
    static func thermalText(_ state: ProcessInfo.ThermalState) -> String {
        switch state {
        case .nominal: return "温度正常，可以下载和推理。"
        case .fair: return "机身有点热，还能用；长时间推理会更热。"
        case .serious: return "机身过热，已暂停下载和推理，凉下来再试。"
        case .critical: return "机身严重过热，已暂停下载和推理，请先降温。"
        @unknown default: return "温度状态未知。"
        }
    }
    static var thermalShortText: String {
        switch QwenEngine.thermalState {
        case .nominal: return "正常"
        case .fair: return "偏热"
        case .serious: return "过热（已暂停）"
        case .critical: return "严重过热（已暂停）"
        @unknown default: return "未知"
        }
    }
    /// 一句话汇总，供控制中心与面板共用；available 口径不变，此处只做展示归因。
    var summaryText: String {
        if working {
            return total > 0 ? "下载中 \(Int(Double(done) * 100 / Double(total)))%" : "下载准备中"
        }
        if inferring { return "推理中" }
        if !QwenEngine.eligibleDevice { return "设备不满足试点条件" }
        if QwenEngine.thermalState == .serious || QwenEngine.thermalState == .critical {
            return "过热暂停，凉下来再试"
        }
        if !installed { return (occupiedBytes ?? 0) > 0 ? "未装完（有未完成文件可续）" : "未安装" }
        return "可用"
    }

    func refresh() async {
        installed = await QwenEngine.shared.isInstalled()
        occupiedBytes = await QwenEngine.shared.storageUsageBytes()
        freeBytes = await QwenEngine.shared.freeSpaceBytes()
    }

    /// 658 校验/下载失败大白话：只翻译已知类别，未知保留原文不猜。
    nonisolated static func plainError(_ message: String) -> String {
        let m = message.lowercased()
        if m.contains("integrity") || message.contains("校验") {
            return "文件校验没通过（下载不完整或已损坏）。已校验的完整文件保留，点「下载 / 继续」只补坏的，不用从头下。"
        }
        if m.contains("space") || message.contains("空间") {
            return "手机空间不够。先清出约 2.2 GB（模型加校验预留）再继续，已下载部分保留。"
        }
        if m.contains("network") || m.contains("offline") || message.contains("网络") {
            return "网络中断。连上非蜂窝 Wi-Fi 后点「下载 / 继续」，已校验文件不用重下。"
        }
        if m.contains("unsupported") || message.contains("过热") {
            return "当前状态不允许下载（过热或设备不满足试点条件），凉下来或换设备再试。"
        }
        return message
    }

    /// 空间是否够装完整模型（含 500MB 校验预留，与引擎下载门槛一致）。
    nonisolated static func spaceSufficient(free: Int64?, occupied: Int64?,
                                            expected: Int64) -> Bool? {
        guard let free else { return nil }
        let remaining = max(0, expected - (occupied ?? 0))
        return free > remaining + 500_000_000
    }

    /// 统一跟踪一次推理：记录开始时刻与耗时，并保存可取消句柄。
    /// 调用方任务被取消时转发取消到推理任务，不改变原有取消语义。
    func runInference(_ operation: @escaping @Sendable () async throws -> String) async throws -> String {
        // 660 串行队列：已有推理在跑时排队等待（明示排队数），
        // 不再并发跑第二个（防内存叠加）；等待中可取消。
        if inferenceTask != nil {
            waitingCount += 1
            defer { waitingCount -= 1 }
            while inferenceTask != nil {
                try Task.checkCancellation()
                try await Task.sleep(nanoseconds: 200_000_000)
            }
        }
        let started = Date()
        inferenceStartedAt = started
        cancelRequested = false
        let running = Task { try await operation() }
        inferenceTask = running
        defer {
            inferenceTask = nil
            inferenceStartedAt = nil
            lastInferenceSeconds = Date().timeIntervalSince(started)
        }
        let output = try await withTaskCancellationHandler {
            try await running.value
        } onCancel: {
            running.cancel()
        }
        inferenceHistory = Self.appendingInference(
            InferenceRecord(date: Date(),
                            seconds: Date().timeIntervalSince(started),
                            outputChars: output.count),
            to: inferenceHistory)
        return output
    }
    func cancelInference() {
        cancelRequested = true
        inferenceTask?.cancel()
    }

    func install() {
        guard !working else { return }
        working = true; done = 0; total = 0; status = "检查模型清单"
        let id = UUID(); generation = id
        task = Task { @MainActor in
            defer { working = false; task = nil; generation = nil }
            do {
                try await QwenEngine.shared.install { [weak self] done, total, name in
                    Task { @MainActor in
                        guard let self, self.generation == id else { return }
                        self.done = done; self.total = total; self.status = name
                    }
                }
                status = "文件已安装，首次推理前重新校验"
            } catch is CancellationError {
                status = "已取消；已校验的完整文件保留，下次继续"
            } catch {
                status = "安装未完成：" + Self.plainError(error.localizedDescription)
            }
            await refresh()
        }
    }
    func cancel() { task?.cancel() }
    /// 659 快速自检：只核文件齐全与大小，不算哈希、不联网。
    func runQuickCheck() {
        quickCheckText = "正在快速自检…"
        Task { @MainActor in
            let ok = await QwenEngine.shared.quickIntegrityCheck()
            quickCheckText = ok
                ? "快速自检通过：模型文件齐全、大小一致（完整哈希校验在推理前执行）。"
                : "快速自检未通过：模型文件不齐或大小不符。点「下载 / 继续」只补缺的或坏的。"
        }
    }
    func remove() {
        guard !working else { return }
        working = true
        Task { @MainActor in
            defer { working = false }
            do { try await QwenEngine.shared.remove(); status = "已删除模型目录，空间已释放；档案与历史未动" }
            catch { status = "删除失败：" + error.localizedDescription }
            await refresh()
        }
    }
}

@MainActor
struct QwenLocalProvider: LocalAIProvider {
    var displayName: String { QwenEngine.title }
    var isAvailable: Bool { QwenModelState.shared.available }
    func select(question: String, facts: [LocalAIFact]) async throws -> String {
        let prompt = try LocalAISelection.prompt(question: question, facts: facts)
        return try await QwenModelState.shared.runInference {
            try await QwenEngine.shared.select(prompt: prompt)
        }
    }
}

@MainActor
struct QwenModelPanel: View {
    @ObservedObject var model: QwenModelState
    let inferenceBusy: Bool
    @State private var confirm = false
    @State private var confirmDelete = false

    var body: some View {
        VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
            Text("Qwen 本地模型".scriptConverted).font(.headline).foregroundStyle(Ky.ink).accessibilityAddTraits(.isHeader)
            Text("权重 \(QwenModelState.byteText(QwenEngine.expectedWeightBytes))，另有少量配置文件 · 仅非蜂窝、非计费网络主动下载 · 默认不下载。".scriptConverted)
                .font(.caption).foregroundStyle(Ky.sub)
            Text("试点要求真机及至少约 6 GB 物理内存；不保证所有设备可运行。当前仅按完整文件续传，暂停或退出会取消当前文件。".scriptConverted)
                .font(.caption).foregroundStyle(Ky.sub)
            Text(model.installed ? "文件已安装（推理前完整校验）".scriptConverted : "未安装完整模型".scriptConverted)
                .font(.callout).foregroundStyle(Ky.sub)
                .accessibilityLabel("模型状态".scriptConverted).accessibilityValue(model.installed ? "文件已安装，推理前完整校验".scriptConverted : "未安装完整模型".scriptConverted)
            if !QwenEngine.eligibleDevice { Text("当前设备不满足试点运行条件。".scriptConverted).font(.caption).foregroundStyle(Ky.sub) }
            LabeledContent("已占空间".scriptConverted, value: (model.occupiedBytes.map {
                QwenModelState.byteText($0) + (model.installed ? "（完整模型）" : $0 > 0 ? "（未完成下载）" : "")
            } ?? "统计中").scriptConverted)
                .font(.callout).foregroundStyle(Ky.sub)
                .accessibilityLabel("模型已占空间".scriptConverted)
                .accessibilityValue((model.occupiedBytes.map { QwenModelState.byteText($0) } ?? "统计中").scriptConverted)
            if !model.installed, (model.occupiedBytes ?? 0) > 0 {
                Text("断点续传状态：已有 \(QwenModelState.byteText(model.occupiedBytes ?? 0)) 未完成文件。点「下载 / 继续」会先逐个校验，已完整的跳过、只补缺的或坏的；当前文件下到一半被取消时，该文件需重下。".scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
            }
            if !model.installed {
                LabeledContent("可用空间".scriptConverted, value: (model.freeBytes.map(QwenModelState.byteText) ?? "统计中").scriptConverted)
                    .font(.callout).foregroundStyle(Ky.sub)
                if QwenModelState.spaceSufficient(free: model.freeBytes,
                                                   occupied: model.occupiedBytes,
                                                   expected: QwenEngine.expectedWeightBytes) == false {
                    Text("空间预检：可用空间不够装完整模型（另需约 500 MB 校验预留）。先清理空间再下载，免得下到一半失败。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.cinnabar)
                        .accessibilityLabel("空间预检不足，先清理空间再下载".scriptConverted)
                }
            }
            // 热状态/低电量每 5 秒刷新一次快照，不靠其他状态变化带动重绘。
            TimelineView(.periodic(from: .now, by: 5)) { _ in
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                    Text(QwenModelState.thermalText(QwenEngine.thermalState).scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                    if QwenEngine.lowPowerMode {
                        Text("低电量模式开着：推理后不保留热模型，下次会重新加载、慢一些；关掉低电量模式会快一点。".scriptConverted)
                            .font(.caption).foregroundStyle(Ky.sub)
                    }
                }
            }
            if model.total > 0 {
                ProgressView(value: Double(model.done), total: Double(model.total))
                    .tint(Ky.qingdai)
                    .accessibilityLabel("模型下载进度".scriptConverted)
                    .accessibilityValue(String(format: "已下载 %.0f%%", Double(model.done) * 100 / Double(model.total)).scriptConverted)
                    .accessibilityIdentifier("qwen.downloadProgress")
                Text(String(format: "已下载 %.0f%% · %.0f / %.0f MB",
                            Double(model.done) * 100 / Double(model.total),
                            Double(model.done) / 1_000_000, Double(model.total) / 1_000_000).scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
            }
            LabeledContent("推理队列".scriptConverted, value: model.queueStatusText.scriptConverted)
                .font(.callout).foregroundStyle(Ky.sub)
                .accessibilityIdentifier("qwen.queue")
            if let started = model.inferenceStartedAt {
                TimelineView(.periodic(from: started, by: 1)) { context in
                    Text("推理中 · 已用 \(max(0, Int(context.date.timeIntervalSince(started)))) 秒".scriptConverted)
                        .font(.callout).foregroundStyle(Ky.sub)
                }
                HStack {
                    Button(model.cancelRequested ? "已请求取消".scriptConverted : "取消推理".scriptConverted) { model.cancelInference() }
                        .buttonStyle(.bordered).tint(Ky.qingdai).disabled(model.cancelRequested)
                    Text("取消后当前这一步结束即停，不删模型、不影响档案。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                }
            } else if inferenceBusy {
                Text("推理中（由其他页面发起，在发起页面可取消）。".scriptConverted)
                    .font(.callout).foregroundStyle(Ky.sub)
            } else if let seconds = model.lastInferenceSeconds {
                Text(String(format: "上次运行用时 %.1f 秒（含取消或未完成）。", seconds).scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
            }
            if !model.inferenceHistory.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text("最近推理（只记耗时与字数，不存内容）".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                    if let stats = QwenModelState.historyStats(model.inferenceHistory) {
                        Text(String(format: "近 %d 次平均 %.1f 秒 · 约 %.0f 字/秒（本机实测，不作性能承诺）",
                                    stats.count, stats.averageSeconds,
                                    stats.charsPerSecond).scriptConverted)
                            .font(.caption).foregroundStyle(Ky.sub)
                            .accessibilityIdentifier("qwen.historyStats")
                    }
                    ForEach(model.inferenceHistory) { record in
                        Text(("\(record.date.formatted(date: .omitted, time: .shortened)) · "
                             + String(format: "%.1f 秒", record.seconds)
                             + " · 输出 \(record.outputChars) 字").scriptConverted)
                            .font(.caption).foregroundStyle(Ky.sub)
                    }
                    HStack(spacing: KanyuV6.Metric.rowGap) {
                        ShareLink(item: QwenModelState.historyExportText(
                            model.inferenceHistory)) {
                            Label("导出推理记录".scriptConverted, systemImage: "square.and.arrow.up")
                                .font(.caption).frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                        }.accessibilityIdentifier("qwen.exportHistory")
                        Button("清除推理记录".scriptConverted) { model.clearInferenceHistory() }
                            .buttonStyle(.borderless).tint(Ky.qingdai).font(.caption).frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                            .accessibilityHint("只清耗时与字数记录，不删模型".scriptConverted)
                    }
                }
            }
            if !model.quickCheckText.isEmpty {
                Text(model.quickCheckText.scriptConverted).font(.caption).foregroundStyle(Ky.sub)
            }
            if !model.status.isEmpty { Text(model.status.scriptConverted).font(.caption).foregroundStyle(Ky.sub) }
            HStack {
                if model.working {
                    Button("取消下载".scriptConverted) { model.cancel() }.buttonStyle(.bordered).tint(Ky.qingdai).accessibilityHint("已校验的完整文件保留，下次继续".scriptConverted)
                } else {
                    Button("下载 / 继续".scriptConverted) { confirm = true }
                        .buttonStyle(.borderedProminent).tint(Ky.qingdai)
                        .accessibilityHint("约 1.72 GB，仅非蜂窝、非计费网络，下载前会再次确认".scriptConverted)
                        .accessibilityIdentifier("qwen.download")
                        .disabled(model.installed || !QwenEngine.eligibleDevice || inferenceBusy || model.inferring)
                    Button("快速自检".scriptConverted) { model.runQuickCheck() }
                        .buttonStyle(.bordered).tint(Ky.qingdai)
                        .disabled(model.working || inferenceBusy || model.inferring)
                        .accessibilityHint("只核模型文件齐全与大小，不算哈希、不联网".scriptConverted)
                        .accessibilityIdentifier("qwen.quickCheck")
                    Button("删除文件".scriptConverted, role: .destructive) { confirmDelete = true }
                        .buttonStyle(.bordered).tint(Ky.qingdai)
                        .disabled(inferenceBusy || model.inferring || (!model.installed && (model.occupiedBytes ?? 0) == 0))
                        .accessibilityHint("删除完整与未完成模型文件，删除前会再次确认".scriptConverted)
                }
            }
        }
        .confirmationDialog("仅下载公开模型文件，权重 \(QwenModelState.byteText(QwenEngine.expectedWeightBytes))，另需预留校验空间，不上传档案。".scriptConverted, isPresented: $confirm, titleVisibility: .visible) {
            Button("开始下载".scriptConverted) { model.install() }
            Button("取消".scriptConverted, role: .cancel) {}
        }
        .confirmationDialog("删除模型文件，释放 \(model.occupiedBytes.map(QwenModelState.byteText) ?? "已占") 空间？".scriptConverted,
                            isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("只删模型目录".scriptConverted, role: .destructive) { model.remove() }
            Button("取消".scriptConverted, role: .cancel) {}
        } message: {
            Text("只删除完整与未完成的模型文件，不删档案、历史与报告。删除后要用需重新下载。".scriptConverted)
        }
        .task { await model.refresh() }
    }
}
