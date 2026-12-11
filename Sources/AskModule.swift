// Local-only Ask pilot. Existing response schemas are retained for legacy
// compatibility tests; no former HTTP client is included.
import SwiftUI
import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

struct AskFact: Decodable, Identifiable {
    var id: String { engine + "·" + field }
    let engine: String
    let field: String
    let text: String
}

struct AskResponse: Decodable {
    let answer: String
    let degraded: Bool
    let degradedReason: String?
    let refused: Bool
    let model: String?
    let facts: [AskFact]
    let caveats: [String]
    // G5 可信度标签（与 Web ask.py _confidence 同口径，封闭集合：高／中／降级／拒绝）：
    // 服务端有值时直接采用；缺失（旧响应）时按 refused／degraded／答案是否含
    // “盘上无据”同口径推导，绝不把降级答案包装成高可信。
    let confidence: String?
    let confidenceReason: String?

    enum CodingKeys: String, CodingKey {
        case answer
        case degraded
        case degradedReason = "degraded_reason"
        case refused
        case model
        case facts
        case caveats
        case confidence
        case confidenceReason = "confidence_reason"
    }

    var confidenceLabel: String {
        if refused { return "拒绝" }
        if degraded { return "降级" }
        if let c = confidence, ["高", "中", "降级", "拒绝"].contains(c) { return c }
        return "未标注"
    }

    var confidenceDetail: String {
        if let r = confidenceReason, !r.isEmpty { return r }
        if refused { return "健康落病名／寿数断语类问题，调模型前直接拒绝，不作答。" }
        if degraded { return "降级原因：" + (degradedReason ?? "未注明") + "；答案为事实包原文或提示语，非模型组织结论。" }
        return "服务端未提供逐句校验说明；请核对下方盘面事实。可信度标签不代表现实事件发生概率。"
    }
}

struct AskHistoryItem: Codable, Identifiable {
    var id: String { at + question }
    let question: String
    let answer: String
    let degraded: Bool
    let at: String
    // G5：提问当时服务端给的可信度标签＋定档依据（旧记录无此二键，解码为 nil，显示“未标注”）
    let confidence: String?
    let confidenceDetail: String?
    init(question: String, answer: String, degraded: Bool, at: String, confidence: String? = nil, confidenceDetail: String? = nil) {
        self.question = question
        self.answer = answer
        self.degraded = degraded
        self.at = at
        self.confidence = confidence
        self.confidenceDetail = confidenceDetail
    }
}

@MainActor
struct AppleLocalAIProvider: LocalAIProvider {
    let displayName = "Apple Intelligence"
    var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) { return SystemLanguageModel.default.isAvailable }
        #endif
        return false
    }
    enum Failure: Error { case unavailable }
    func select(question: String, facts: [LocalAIFact]) async throws -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), SystemLanguageModel.default.isAvailable {
            let prompt = try LocalAISelection.prompt(question: question, facts: facts)
            let session = LanguageModelSession(instructions: "只做给定事实 ID 的相关性筛选，返回 JSON 字符串数组，不输出任何其他文字。")
            let response = try await session.respond(to: prompt)
            return response.content
        }
        #endif
        throw Failure.unavailable
    }
}

@MainActor
enum LocalBaziFactSource {
    static func snapshot(_ person: Person) -> LocalAIFactSnapshot? {
        guard person.birthEpoch.isFinite, ["M", "F"].contains(person.gender),
              !person.useLongitude || (person.longitude.isFinite && (-180.0...180.0).contains(person.longitude))
        else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        let lower = cal.date(from: DateComponents(year: 1900, month: 1, day: 1))!
        let upper = cal.date(from: DateComponents(year: 2101, month: 1, day: 1))!
        guard person.birthDate >= lower, person.birthDate < upper else { return nil }
        // Direct calculation avoids conflating nil longitude and zero longitude in a cache key.
        let sect = AppSettings.baziSect
        let c = BaziEngine.paipan(clock: person.birthDate, gender: person.gender,
                                   longitude: person.useLongitude ? person.longitude : nil)
        let rows: [(String, String, String)] = [
            ("pillars", "四柱（年/月/日/时）", c.pillars.joined(separator: " · ")),
            ("day_master", "日主", c.rizhu),
            ("ten_gods", "四干十神", c.stemShiShen.joined(separator: " · ")),
            ("hidden_stems", "四支藏干", c.hideGan.map { $0.joined(separator: " ") }.joined(separator: " · ")),
            ("hidden_ten_gods", "藏干十神", c.hideShiShen.map { $0.joined(separator: " ") }.joined(separator: " · ")),
            ("growth", "十二长生", c.diShi.joined(separator: " · ")),
            ("nayin", "纳音", c.naYin.joined(separator: " · ")),
            ("empty_branches", "旬空", c.xunKong),
            ("lunar", "农历", c.lunarText),
            ("direction", "起运方向", c.qiyunDirection),
            ("start", "起运日期", c.qiyunDate),
            ("decades", "大运干支", c.dayunGanZhi.joined(separator: " · "))
        ]
        let facts = rows.filter { !$0.2.isEmpty }.map { LocalAIFact(id: $0.0, title: $0.1, value: $0.2) }
        return LocalAIFactSnapshot(id: UUID(), ownerID: person.id, capturedAt: Date(),
            rule: "BaziEngine.paipan · UTC+08:00 · 晚子时 sect \(sect) · " + (person.useLongitude ? "真太阳时" : "钟表时间"),
            facts: facts)
    }
}

@MainActor
final class LocalAskController: ObservableObject {
    static let shared = LocalAskController()
    private let store = LocalAIHistory(defaults: .standard)
    private var gate = LocalAIRequestGate()
    private var task: Task<Void, Never>?
    private var selectedPerson: Person?
    @Published private(set) var selectedID: UUID?
    @Published var question = ""
    @Published private(set) var result: LocalAIHistoryRecord?
    @Published private(set) var history: [LocalAIHistoryRecord] = []
    @Published private(set) var busy = false
    @Published private(set) var notice = ""
    @Published var enabled = UserDefaults.standard.bool(forKey: "kanyu.localai.enabled") {
        didSet {
            UserDefaults.standard.set(enabled, forKey: "kanyu.localai.enabled")
            if !enabled { cancel(); result = nil }
        }
    }
    @Published var keepHistory = UserDefaults.standard.bool(forKey: "kanyu.localai.keepHistory") {
        didSet { UserDefaults.standard.set(keepHistory, forKey: "kanyu.localai.keepHistory") }
    }

    var hasLegacyHistory: Bool {
        UserDefaults.standard.object(forKey: LocalAIHistory.legacyKey) != nil
    }

    func cancel() {
        gate.invalidate()
        task?.cancel()
        task = nil
        busy = false
    }

    func select(_ person: Person?) {
        cancel()
        selectedPerson = person
        selectedID = person?.id
        question = ""
        result = nil
        notice = ""
        reloadHistory()
    }

    func reconcile(_ people: [Person]) {
        guard let id = selectedID else { return }
        let current = people.first(where: { $0.id == id })
        if current != selectedPerson { select(current) }
    }

    func personRemoved(_ id: UUID) {
        if selectedID == id { select(nil) }
        store.clear(id)
    }

    func clearHistory(expectedOwnerID: UUID?) {
        guard let id = selectedID, id == expectedOwnerID else { return }
        cancel()
        result = nil
        store.clear(id)
        history = []
        notice = "已清除当前人物的新版本地历史。"
    }

    private func reloadHistory() {
        history = []
        guard let id = selectedID else { return }
        do { history = try store.read(id) }
        catch { notice = "历史文件无法读取，原数据已保留；不会自动覆盖。" }
    }

    func submit(peopleStore: PeopleStore, provider: (any LocalAIProvider)? = nil) {
        guard !busy else { return }
        let provider = provider ?? AppleLocalAIProvider()
        guard let id = selectedID, let person = peopleStore.people.first(where: { $0.id == id }),
              let snapshot = LocalBaziFactSource.snapshot(person) else {
            notice = "请选择有效人物档案；本试点仅支持 1900–2100 年的八字盘面。"
            return
        }
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (2...200).contains(q.count) else { notice = "问题须为 2–200 字。"; return }
        let sect = AppSettings.baziSect
        selectedPerson = person
        notice = ""
        result = nil
        busy = true
        let ticket = gate.begin(ownerID: id, snapshotID: snapshot.id)
        let useModel = enabled
        task = Task { @MainActor [weak self, weak peopleStore] in
            guard let self else { return }
            defer {
                if self.gate.accepts(ticket) {
                    self.gate.finish(ticket)
                    self.busy = false
                    self.task = nil
                }
            }
            var chosen = snapshot.facts
            var source = useModel ? "模型不可用：仅展示本机盘面" : "AI 已关闭：仅展示本机盘面"
            if useModel && provider.isAvailable {
                do {
                    let raw = try await provider.select(question: q, facts: snapshot.facts)
                    if let validated = LocalAISelection.validate(raw, facts: snapshot.facts) {
                        chosen = validated
                        source = "Apple 端侧模型筛选 · 事实原文"
                    } else {
                        source = "模型输出未通过白名单校验：仅展示本机盘面"
                    }
                } catch {
                    source = "端侧模型未完成：仅展示本机盘面"
                }
            }
            guard !Task.isCancelled, self.gate.accepts(ticket), self.selectedID == id,
                  peopleStore?.people.first(where: { $0.id == id }) == person,
                  AppSettings.baziSect == sect, self.enabled == useModel else { return }
            let record = LocalAIHistoryRecord(id: ticket.id, ownerID: id, question: q,
                facts: chosen, capturedAt: snapshot.capturedAt, rule: snapshot.rule, source: source)
            self.result = record
            if self.keepHistory {
                do {
                    try self.store.append(record, ownerID: id)
                    self.reloadHistory()
                } catch { self.notice = "历史保存失败；原记录未被自动覆盖。" }
            }
        }
    }
}

@MainActor
struct AskView: View {
    @EnvironmentObject private var peopleStore: PeopleStore
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var controller = LocalAskController.shared
    @State private var showClear = false
    @State private var clearOwner: UUID?

    private var selection: Binding<UUID?> {
        Binding(get: { controller.selectedID }, set: { id in
            controller.select(id.flatMap { value in peopleStore.people.first { $0.id == value } })
        })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("本地智能问答").font(.system(.title2, design: .serif)).bold().foregroundStyle(Ky.ink)
                    Text("本地试点 · 八字事实筛选").font(.subheadline).foregroundStyle(Ky.sub)
                    Toggle("启用端侧 AI", isOn: $controller.enabled)
                    Label(AppleLocalAIProvider().isAvailable ? "Apple Intelligence 可用" : "Apple Intelligence 暂不可用", systemImage: "cpu")
                        .font(.callout).foregroundStyle(Ky.sub)
                    Text("仅使用设备上的 Apple 模型；不向旧问答服务器上传问题或人物资料。Qwen 尚未接入，当前没有云模型或自动模型下载。")
                        .font(.caption).foregroundStyle(Ky.sub)
                }.padding().background(Ky.card).clipShape(RoundedRectangle(cornerRadius: 14))
                Picker("命主", selection: selection) {
                    Text("请选择人物").tag(nil as UUID?)
                    ForEach(peopleStore.people) { p in Text(p.name).tag(Optional(p.id)) }
                }.pickerStyle(.menu)
                Text("模型只筛选引擎已生成的盘面字段，显示原文而不是自由生成的断语。不能据此判断疾病、寿命、投资或其他现实结果。")
                    .font(.caption).foregroundStyle(Ky.sub)
                TextField("例如：四柱与日主是什么", text: $controller.question)
                    .textFieldStyle(.roundedBorder)
                    .disabled(controller.busy)
                HStack {
                    Button {
                        controller.submit(peopleStore: peopleStore)
                    } label: {
                        Label(controller.enabled ? "筛选盘面事实" : "查看本机盘面", systemImage: "sparkles")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(controller.busy || controller.selectedID == nil || !(2...200).contains(controller.question.trimmingCharacters(in: .whitespacesAndNewlines).count))
                    if controller.busy {
                        Button("取消") { controller.cancel() }.buttonStyle(.bordered)
                    }
                }
                if controller.busy { KyLoadingState(title: "正在处理本机盘面…") }
                if !controller.notice.isEmpty { Text(controller.notice).font(.callout).foregroundStyle(Ky.sub) }
                if let record = controller.result { recordCard(record) }

                VStack(alignment: .leading, spacing: 8) {
                    Toggle("保存当前人物问答记录", isOn: $controller.keepHistory)
                    Text("默认不保存新记录。新历史按 UUID 分开，当前仅本机存储，暂未加入 App 手动备份包。")
                        .font(.caption).foregroundStyle(Ky.sub)
                    if controller.hasLegacyHistory {
                        Text("旧版全局问答已原样保留；因归属未知，不在人物历史中显示或自动迁移。")
                            .font(.caption).foregroundStyle(Ky.sub)
                    }
                    if controller.selectedID != nil {
                        Button("清除当前人物的新历史", role: .destructive) {
                            clearOwner = controller.selectedID
                            showClear = true
                        }
                            .confirmationDialog("清除当前人物的新历史？", isPresented: $showClear) {
                                Button("清除", role: .destructive) { controller.clearHistory(expectedOwnerID: clearOwner) }
                                Button("取消", role: .cancel) {}
                            }
                    }
                    ForEach(controller.history) { record in
                        DisclosureGroup(record.question) { recordCard(record) }
                    }
                }.padding().background(Ky.card).clipShape(RoundedRectangle(cornerRadius: 14))
            }.padding()
        }
        .background(Ky.bg)
        .navigationTitle("本地智能问答")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { controller.reconcile(peopleStore.people) }
        .onChange(of: peopleStore.people) { _, people in controller.reconcile(people) }
        .onChange(of: scenePhase) { _, phase in if phase != .active { controller.cancel() } }
        .onDisappear { controller.cancel() }
    }

    private func recordCard(_ r: LocalAIHistoryRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(r.source).font(.headline).foregroundStyle(Ky.qingdai)
            Text(r.rule).font(.caption).foregroundStyle(Ky.sub)
            Text(r.capturedAt, style: .date).font(.caption).foregroundStyle(Ky.sub)
            if r.facts.isEmpty {
                Text("盘上无据：当前试点未匹配可展示的字段。").foregroundStyle(Ky.sub)
            }
            ForEach(r.facts) { f in
                VStack(alignment: .leading, spacing: 4) {
                    Text(f.title).font(.caption).foregroundStyle(Ky.sub)
                    Text(f.value).font(.body).foregroundStyle(Ky.ink)
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
            .padding().background(Ky.card).clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
