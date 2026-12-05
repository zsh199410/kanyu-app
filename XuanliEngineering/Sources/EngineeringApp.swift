import SwiftUI

@main struct XuanliEngineeringApp: App {
    var body: some Scene { WindowGroup { XLServiceBench() } }
}
struct XLServiceBench: View {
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
                        Toggle("同意发送本次问题到该服务", isOn: $consent)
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
                }
            }.navigationTitle("玄理阁·服务验证")
            .onDisappear { task?.cancel() }
            .onChange(of: remote) { _ in consent = false }
            .onChange(of: endpoint) { _ in consent = false }
        }
    }
    @MainActor private func start() {
        guard task == nil else { return }
        let isRemote = remote, accepted = consent, address = endpoint, name = model, secret = apiKey, q = question
        consent = false; output = ""; status = "正在生成"
        task = Task { @MainActor in
            defer { task = nil }
            do {
                let prompt = try XLPrompt.build(question: q, chart: nil, sources: [])
                if isRemote {
                    let e = try XLEndpoint(address)
                    try await XLLANInference(endpoint: e, model: name).generate(prompt: prompt, consent: accepted, apiKey: secret) { output += $0 }
                } else {
                    try await XLSystemInference.generate(prompt: prompt) { output = $0 }
                }
                try Task.checkCancellation()
                status = output.isEmpty ? "完成，未返回文本" : "完成"
            } catch {
                status = Task.isCancelled ? "已取消（部分输出未验收）" : "失败：\(error.localizedDescription)"
            }
        }
    }
}
