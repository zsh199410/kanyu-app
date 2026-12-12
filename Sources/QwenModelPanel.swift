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
    private var task: Task<Void, Never>?
    private var generation: UUID?
    var available: Bool { installed && !working && QwenEngine.eligibleDevice }

    func refresh() async { installed = await QwenEngine.shared.isInstalled() }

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
                status = "安装未完成：" + error.localizedDescription
            }
            await refresh()
        }
    }
    func cancel() { task?.cancel() }
    func remove() {
        guard !working else { return }
        working = true
        Task { @MainActor in
            defer { working = false }
            do { try await QwenEngine.shared.remove(); status = "已删除本地模型文件" }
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
        try await QwenEngine.shared.select(prompt: LocalAISelection.prompt(question: question, facts: facts))
    }
}

@MainActor
struct QwenModelPanel: View {
    @ObservedObject var model: QwenModelState
    let inferenceBusy: Bool
    @State private var confirm = false
    @State private var confirmDelete = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Qwen 本地模型").font(.headline).foregroundStyle(Ky.ink)
            Text("约 1.72 GB 权重 · 仅非蜂窝、非计费网络主动下载 · 默认不下载。")
                .font(.caption).foregroundStyle(Ky.sub)
            Text("试点要求真机及至少约 6 GB 物理内存；不保证所有设备可运行。当前仅按完整文件续传，暂停或退出会取消当前文件。")
                .font(.caption).foregroundStyle(Ky.sub)
            Text(model.installed ? "文件已安装（推理前完整校验）" : "未安装完整模型")
                .font(.callout).foregroundStyle(Ky.sub)
            if !QwenEngine.eligibleDevice { Text("当前设备不满足试点运行条件。").font(.caption).foregroundStyle(Ky.sub) }
            if model.total > 0 {
                ProgressView(value: Double(model.done), total: Double(model.total))
                Text(String(format: "已下载 %.0f%% · %.0f / %.0f MB",
                            Double(model.done) * 100 / Double(model.total),
                            Double(model.done) / 1_000_000, Double(model.total) / 1_000_000))
                    .font(.caption).foregroundStyle(Ky.sub)
            }
            if !model.status.isEmpty { Text(model.status).font(.caption).foregroundStyle(Ky.sub) }
            HStack {
                if model.working {
                    Button("取消下载") { model.cancel() }.buttonStyle(.bordered)
                } else {
                    Button("下载 / 继续") { confirm = true }
                        .buttonStyle(.borderedProminent)
                        .disabled(model.installed || !QwenEngine.eligibleDevice || inferenceBusy)
                    Button("删除文件", role: .destructive) { confirmDelete = true }
                        .buttonStyle(.bordered).disabled(inferenceBusy)
                }
            }
        }
        .confirmationDialog("仅下载公开模型文件，约需 1.8 GB 网络流量及额外存储，不上传档案。", isPresented: $confirm) {
            Button("开始下载") { model.install() }
            Button("取消", role: .cancel) {}
        }
        .confirmationDialog("删除完整与未完成模型文件？", isPresented: $confirmDelete) {
            Button("删除", role: .destructive) { model.remove() }
            Button("取消", role: .cancel) {}
        }
    }
}
