import SwiftUI

@main struct XuanliEngineeringApp: App {
    var body: some Scene { WindowGroup { XL22Root() } }
}
struct XLServiceBench: View {
    @State private var store = XLDataStore(root: URL.applicationSupportDirectory.appendingPathComponent("XLPrivateData"))
    @State private var profiles: [XLProfile] = []
    @State private var owner: UUID?
    @State private var selectedSources: [XLSource] = []
    @State private var saveResult = false
    @State private var question = ""
    @State private var endpoint = ""
    @State private var model = ""
    @State private var apiKey = ""
    @State private var consent = false
    @State private var remote = false
    @State private var output = ""
    @State private var status = "未运行"
    @State private var task: Task<Void, Never>?
    var body: some View {
        NavigationStack {
            Form {
                Section("档案及知识库") {
                    NavigationLink("人物与历史记录") { XLHistoryView(store: store) }.disabled(task != nil)
                    NavigationLink("本地古籍知识库") { XLClassicsView(store: store) }.disabled(task != nil)
                    NavigationLink("专业命书及海报验证") { XL31PublicationView(store: store) }.disabled(task != nil)
                    Picker("保存到档案", selection: $owner) {
                        Text("不选择").tag(UUID?.none)
                        ForEach(profiles) { Text($0.name).tag(Optional($0.id)) }
                    }
                    Toggle("本次完成后保存问答", isOn: $saveResult).disabled(owner == nil)
                    Text("引用资料可能随问题发送到所选 HTTPS 服务；档案名称、历史记录不会自动发送。").font(.footnote)
                }.disabled(task != nil)
                Section("模型文件") {
                    NavigationLink("模型管理与断点下载") { XLModelManagerView() }.disabled(task != nil)
                }
                Section("工程验证，不是正式五页界面") {
                    Picker("推理方式", selection: $remote) {
                        Text("手机系统模型").tag(false)
                        Text("HTTPS 模型服务").tag(true)
                    }.disabled(task != nil)
                    if remote {
                        TextField("HTTPS API 根地址（含 /v1）", text: $endpoint)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                        TextField("模型名称", text: $model)
                        SecureField("临时 API 密钥（不保存）", text: $apiKey)
                        Toggle("同意发送本次问题与检索资料到该服务", isOn: $consent)
                    } else {
                        Text(XLSystemInference.available ? "系统本地模型可用" : "系统本地模型不可用")
                    }
                }.disabled(task != nil)
                Section("输入") {
                    TextEditor(text: $question).frame(minHeight: 90)
                        .accessibilityLabel("问题").disabled(task != nil)
                    Button("开始推理") { start() }
                        .disabled(task != nil || question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (remote && !consent))
                    Button("取消") { task?.cancel() }.disabled(task == nil)
                }
                Section("状态与输出") {
                    Text(status)
                    Text(output).textSelection(.enabled)
                    ForEach(selectedSources) { source in
                        VStack(alignment: .leading) {
                            Text(source.title).font(.caption).bold()
                            Text(source.excerpt).font(.caption)
                            if let url = XLClassicsSeed.sourceURL(id: source.id) { Link("查看原典出处", destination: url) }
                        }
                    }
                }
            }.navigationTitle("玄理阁·服务验证")
            .task { await loadProfiles() }
            .onDisappear { task?.cancel() }
            .onChange(of: remote) { _ in consent = false }
            .onChange(of: endpoint) { _ in consent = false }
            .onChange(of: question) { _ in consent = false }
            .onChange(of: model) { _ in consent = false }
            .onChange(of: owner) { _ in saveResult = false }
        }
    }
    @MainActor private func loadProfiles() async {
        do {
            profiles = try await store.profiles()
            if let owner, !profiles.contains(where: { $0.id == owner }) { self.owner = nil; saveResult = false }
        } catch { status = error.localizedDescription }
    }
    @MainActor private func start() {
        guard task == nil else { return }
        let isRemote = remote, accepted = consent, address = endpoint, name = model, secret = apiKey, q = question
        let destination = owner, persist = saveResult
        consent = false; saveResult = false; output = ""; selectedSources = []; status = "正在生成"
        task = Task { @MainActor in
            defer { task = nil }
            do {
                let plan = try XL31CitationGuard.prepare(question: q, chart: nil)
                selectedSources = plan.sources
                let prompt = plan.prompt
                var draft = ""
                if isRemote {
                    let e = try XLEndpoint(address)
                    try await XLLANInference(endpoint: e, model: name).generate(prompt: prompt, consent: accepted, apiKey: secret) { draft += $0 }
                } else {
                    try await XLSystemInference.generate(prompt: prompt) { draft = $0 }
                }
                try Task.checkCancellation()
                let validated = try XL31CitationGuard.validate(draft, plan: plan)
                output = validated.text
                status = "完成，逐条引用已核验"
                if persist, let destination, !output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    let record = XLHistoryRecord(id: UUID(), owner: destination, createdAt: Date(), question: q,
                        answer: output, provider: isRemote ? "https" : "system", sourceIDs: validated.sourceIDs)
                    do { try await store.append(record, owner: destination); status = "完成，已保存到所选档案" }
                    catch { status = "生成完成，但保存失败：" + error.localizedDescription }
                }
            } catch {
                status = Task.isCancelled ? "已取消（部分输出未验收）" : "失败：\(error.localizedDescription)"
            }
        }
    }
}
