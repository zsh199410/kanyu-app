import SwiftUI
import UniformTypeIdentifiers

struct XLModelManagerView: View {
    var navigationTitleText: String = "模型文件管理"
    // This view belongs to the validation target, not the final five-page UI.
    @State private var store = XLModelStore(directory: URL.applicationSupportDirectory.appendingPathComponent("XLModels"))
    @State private var downloader = XLModelDownload(staging: URL.applicationSupportDirectory.appendingPathComponent("XLModelStaging"))
    @State private var models: [XLModelMetadata] = []
    @State private var address = ""
    @State private var bytesText = ""
    @State private var digest = ""
    @State private var license = ""
    @State private var confirmed = false
    @State private var showImporter = false
    @State private var showDiscard = false
    @State private var pendingDelete: XLModelMetadata?
    @State private var status = "未运行"
    @State private var received: Int64 = 0
    @State private var total: Int64 = 0
    @State private var work: Task<Void, Never>?
    var body: some View {
        Form {
            Section("模型规格（必须核对发布方）") {
                TextField("SHA256（64位十六进制）", text: $digest)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                TextField("许可证／合法来源", text: $license)
                Button("从文件导入 GGUF") { showImporter = true }
                    .disabled(!XLRangeContract.validDigest(digest) || license.isEmpty)
            }.disabled(work != nil)
            Section("HTTPS 下载／恢复") {
                TextField("直链 HTTPS 文件地址（不允许跳转）", text: $address)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                TextField("精确字节数", text: $bytesText).keyboardType(.numberPad)
                Toggle("已确认来源、文件大小及许可证", isOn: $confirmed)
                Button("开始／继续同一下载") { beginDownload() }.disabled(!confirmed)
                Button("清除下载断点", role: .destructive) { showDiscard = true }
            }.disabled(work != nil)
            Section("下载状态") {
                if total > 0 {
                    ProgressView(value: Double(received), total: Double(total))
                    Text("\(received) / \(total) 字节")
                }
                Text(status).accessibilityLabel("模型操作状态：" + status)
                Button("取消／暂停") { work?.cancel() }.disabled(work == nil)
            }
            Section("已校验归档（不是可推理模型列表）") {
                if models.isEmpty { Text("没有已归档模型").foregroundStyle(.secondary) }
                ForEach(models) { model in
                    VStack(alignment: .leading) {
                        Text(model.name)
                        Text("\(model.bytes) 字节 · " + model.license).font(.caption)
                        Text(model.sha256).font(.caption2).textSelection(.enabled)
                        Button("删除", role: .destructive) { pendingDelete = model }.disabled(work != nil)
                    }
                }
                Text("归档不等于可推理或中文质量验收。").font(.footnote)
            }
            Section("原生 GGUF 运行时专项验证"){
                XL22GGUFProbeView()
            }
        }
        .navigationTitle(navigationTitleText)
        .task { await refresh() }
        .onDisappear { work?.cancel() }
        .onChange(of: address) { _ in confirmed = false }
        .onChange(of: digest) { _ in confirmed = false }
        .onChange(of: bytesText) { _ in confirmed = false }
        .onChange(of: license) { _ in confirmed = false }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
            do {
                if let url = try result.get().first { importFile(url) }
            } catch { status = error.localizedDescription }
        }
        .confirmationDialog("删除未完成的下载断点？", isPresented: $showDiscard, titleVisibility: .visible) {
            Button("确认清除", role: .destructive) { discard() }
        }
        .confirmationDialog("删除模型归档？", isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }), titleVisibility: .visible, presenting: pendingDelete) { model in
            Button("确认删除", role: .destructive) { remove(model.id) }
        }
    }
    @MainActor private func refresh() async {
        do { models = try await store.list() } catch { status = error.localizedDescription }
    }
    @MainActor private func launch(_ job: @escaping @MainActor () async throws -> Void) {
        guard work == nil else { return }
        status = "正在处理"
        work = Task { @MainActor in
            defer { work = nil }
            do { try await job(); status = "操作完成" }
            catch { status = Task.isCancelled ? "已取消；可恢复的已验证分段保留" : error.localizedDescription }
            await refresh()
        }
    }
    @MainActor private func importFile(_ url: URL) {
        let hash = digest, terms = license
        received = 0; total = 0
        launch { _ = try await store.importGGUF(source: url, expectedSHA256: hash, license: terms) }
    }
    @MainActor private func beginDownload() {
        guard confirmed, let size = Int64(bytesText) else { status = "文件字节数无效"; return }
        do {
            let spec = try XLDownloadSpec(address: address, bytes: size, digest: digest, license: license)
            confirmed = false; received = 0; total = size
            launch {
                _ = try await downloader.run(spec: spec, store: store) { done, size in
                    received = done; total = size
                }
            }
        } catch { status = error.localizedDescription }
    }
    @MainActor private func discard() {
        launch { try await downloader.discard(); received = 0; total = 0 }
    }
    @MainActor private func remove(_ id: UUID) {
        pendingDelete = nil
        launch { try await store.remove(id: id) }
    }
}
