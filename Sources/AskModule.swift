// Local-only Ask pilot. Existing response schemas are retained for legacy
// compatibility tests; no former HTTP client is included.
import SwiftUI
import Foundation
import KanyuQwenKit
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

enum LocalFactScope: String, CaseIterable, Identifiable {
    case bazi = "八字", ziwei = "紫微", cross = "双术合参", chenggu = "称骨"
    case qimen = "奇门", meihua = "梅花", yunqi = "五运六气", fengshui = "流年紫白", astro = "星命"
    var id: String { rawValue }
    var usesEventTime: Bool { self == .qimen || self == .meihua }
    var usesYear: Bool { self == .yunqi || self == .fengshui }
}
struct LocalFactInput: Equatable {
    var scope: LocalFactScope = .bazi
    var eventTime = Date()
    var year = ""
    var longitude = ""
    var latitude = ""
    var qimenCorrectTime = false
}
struct LocalFactRules: Equatable {
    let baziSect: Int
    let leapNext: Bool
    let lateZiNext: Bool
    static var current: Self {
        Self(baziSect: AppSettings.baziSect, leapNext: AppSettings.ziweiLeapNext,
             lateZiNext: AppSettings.ziweiLateZiNext)
    }
}

@MainActor
enum LocalMultiFactSource {
    private static var beijing: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        return c
    }
    static func coordinate(_ text: String, maximum: Double) -> Double? {
        guard let v = Double(text.trimmingCharacters(in: .whitespacesAndNewlines)),
              v.isFinite, (-maximum...maximum).contains(v) else { return nil }
        return v
    }
    static func validClock(_ d: Date, longitude: Double?) -> Bool {
        guard d.timeIntervalSince1970.isFinite,
              d >= beijing.date(from: DateComponents(year: 1902, month: 1, day: 1))!,
              d < beijing.date(from: DateComponents(year: 2099, month: 1, day: 1))!
        else { return false }
        // Keep corrected dates inside legacy engines' supported 1901...2099 bounds.
        let corrected = longitude.map { TrueSolarTime.corrected(clock: d, longitude: $0, calendar: beijing) } ?? d
        return (1901...2099).contains(beijing.component(.year, from: corrected))
    }
    static func snapshot(_ person: Person, input: LocalFactInput) -> LocalAIFactSnapshot? {
        let rules = LocalFactRules.current
        let now = Date()
        var rows: [(String, String, String)] = []
        var rule = input.scope.rawValue + " · UTC+08:00"
        func add(_ id: String, _ title: String, _ value: String) {
            if !value.isEmpty { rows.append((id, title, value)) }
        }
        func build() -> LocalAIFactSnapshot? {
            guard !rows.isEmpty, Set(rows.map { $0.0 }).count == rows.count else { return nil }
            return LocalAIFactSnapshot(id: UUID(), ownerID: person.id, capturedAt: now,
                rule: rule, facts: rows.map { LocalAIFact(id: $0.0, title: $0.1, value: $0.2) })
        }

        // Calendar/event facts belong to the selected record, but are not a personal natal chart.
        if input.scope.usesYear {
            guard let year = Int(input.year.trimmingCharacters(in: .whitespacesAndNewlines)),
                  (1900...2100).contains(year) else { return nil }
            rule += " · 指定公历年 \(year) · 年度传统分类，非个人诊断/宅盘"
            if input.scope == .yunqi {
                let a = YunQiFacts.annual(year: year)
                add("year", "年干支", a.yearGanZhi)
                add("yun", "岁运", a.yun + "运" + a.tai)
                add("sitian", "司天", a.sitian)
                add("zaiquan", "在泉", a.zaiquan)
                for i in a.steps.indices {
                    add("qi_\(i)", a.steps[i], "主气：" + a.zhu[i] + "；客气：" + a.ke[i])
                }
            } else {
                let center = FengshuiEngine.annualStar(year: year)
                let plate = FengshuiEngine.fly(center: center, forward: true)
                rule += " · 流年入中顺飞，不含宅向/山向盘"
                add("center", "流年入中星", "\(center) · " + FengshuiEngine.starNames[center])
                for (i, palace) in FengshuiEngine.displayPalaces.enumerated() {
                    if let star = plate[palace], FengshuiEngine.starNames.indices.contains(star) {
                        add("palace_\(i)", palace + "宫", "\(star) · " + FengshuiEngine.starNames[star])
                    }
                }
            }
            return build()
        }

        if input.scope.usesEventTime {
            let lon = coordinate(input.longitude, maximum: 180)
            if input.scope == .meihua || input.qimenCorrectTime {
                guard lon != nil else { return nil }
            }
            let usedLon = input.scope == .meihua || input.qimenCorrectTime ? lon : nil
            guard validClock(input.eventTime, longitude: usedLon) else { return nil }
            rule += " · 起局：" + DisplayTimeReceipt.beijing(input.eventTime)
            rule += usedLon.map { " · 经度 \($0)°（校正）" } ?? " · 不校正"
            if input.scope == .qimen {
                guard let c = QimenEngine.chart(for: input.eventTime, longitude: usedLon, jigong: .kun2, angan: true) else { return nil }
                rule += " · 拆补法、恒寄坤二、布暗干 · 八字晚子时 sect \(rules.baziSect)"
                add("pillars", "起局四柱", c.pillars.joined(separator: " · "))
                add("ju", "阴阳遁/局数", (c.yang ? "阳遁" : "阴遁") + "\(c.ju)局")
                add("jieqi", "节气/三元", c.jieqi + " · " + c.sanyuan)
                add("zhifu", "值符", c.zhiFuStar + " · \(c.zhiFuPalace)宫")
                add("zhishi", "值使", c.zhiShiDoor + " · \(c.zhiShiPalace)宫")
                add("xunshou", "旬首/空亡", c.xunShou + " · " + c.kongWang)
                for (k, p) in c.palaces.sorted(by: { $0.key < $1.key }) {
                    let fields = [p.diStem, p.tianStem ?? "—", p.star ?? "—", p.door ?? "—", p.god ?? "—"]
                    add("palace_\(k)", "\(k)宫（地干/天干/星/门/神）", fields.joined(separator: " · "))
                }
            } else {
                guard let longitude = usedLon else { return nil }
                // Pure engine call, no page action/automatic ForecastStore entry.
                let c = MeihuaEngine.divinate(clock: input.eventTime, lon: longitude, question: "")
                rule += " · 梅花年月日时起卦 · 闰月后半归下月"
                add("ben", "本卦", c.ben.name)
                add("hu", "互卦", c.hu.name)
                add("bian", "变卦", c.bian.name)
                add("moving", "动爻", "\(c.moving)")
                add("tiyong", "体用关系", c.tiyongLabel)
                add("shi_ying", "世/应", "\(c.shi) / \(c.ying)")
                add("lunar", "起卦农历", "\(c.yearBranch)年 \(c.month)月 \(c.day)日 \(c.hourBranch)时")
            }
            return build()
        }

        guard person.birthEpoch.isFinite, ["M", "F"].contains(person.gender),
              !person.useLongitude || (person.longitude.isFinite && (-180.0...180.0).contains(person.longitude))
        else { return nil }
        let lon: Double? = person.useLongitude ? person.longitude : nil
        guard validClock(person.birthDate, longitude: lon) else { return nil }
        rule += " · 出生钟表：" + DisplayTimeReceipt.beijing(person.birthDate)
        if input.scope == .astro {
            guard let x = coordinate(input.longitude, maximum: 180),
                  let y = coordinate(input.latitude, maximum: 89.0),
                  validClock(person.birthDate, longitude: x) else { return nil }
            let c = AstroEngine.calculate(birthDate: person.birthDate, longitude: x, latitude: y)
            rule += " · 明确输入经度 \(x)° / 纬度 \(y)° · 原引擎真太阳时/等宫制近似"
            add("sun", "太阳", c.sunSign.rawValue + String(format: " %.2f°", c.sunDegree))
            add("moon", "月亮", c.moonSign.rawValue + String(format: " %.2f°", c.moonDegree))
            add("asc", "上升", c.ascSign.rawValue + String(format: " %.2f°", c.ascDegree))
            return build()
        }
        if input.scope == .bazi { return LocalBaziFactSource.snapshot(person) }
        rule += lon.map { " · 经度 \($0)°（校正）" } ?? " · 钟表时间"
        rule += " · 八字晚子时 sect \(rules.baziSect)"
        if input.scope == .chenggu {
            let b = BaziEngine.paipan(clock: person.birthDate, gender: person.gender, longitude: lon)
            guard let c = ChengguEngine.from(chart: b) else { return nil }
            rule += " · 传统称骨查表，不引用寿命、富贵断语"
            add("total", "合计（钱）", "\(c.total)")
            for (i, row) in c.rows.enumerated() {
                add("weight_\(i)", row.part + "重", row.key + " · \(row.qian)钱")
            }
            return build()
        }
        let z = ZiweiEngine.chart(clock: person.birthDate, gender: person.gender, longitude: lon)
        rule += " · 紫微闰月归" + (rules.leapNext ? "下月" : "本月") + " · 晚子时" + (rules.lateZiNext ? "次日" : "当日")
        guard z.palaces.count == 12, z.palaces.indices.contains(z.mingGong), z.palaces.indices.contains(z.shenGong) else { return nil }
        if input.scope == .ziwei {
            add("ming", "命宫", String(ZiweiCore.DZ[z.mingGong]))
            add("shen", "身宫", String(ZiweiCore.DZ[z.shenGong]))
            add("ju", "五行局", z.juName)
            add("lunar", "农历", z.lunarText)
            for (i,p) in z.palaces.enumerated() {
                let stars = (p.majors + p.minors).map { $0.star + ($0.mutagen.map { "化" + $0 } ?? "") }
                add("palace_\(i)", p.name + "宫", p.stem + String(ZiweiCore.DZ[i]) + " · " + stars.joined(separator: "、"))
            }
        } else if input.scope == .cross {
            let b = BaziEngine.paipan(clock: person.birthDate, gender: person.gender, longitude: lon)
            guard Set(z.palaces.map(\.name)).isSuperset(of: ["官禄","财帛","田宅","夫妻","疾厄"]) else { return nil }
            rule += " · 合参引擎只取盘面信号，不显示综合断语或健康推断"
            let vs = BaziZiweiCrossEngine.verdicts(bazi: b, ziwei: z)
            for (i,v) in vs.enumerated() where v.title != "健康" {
                add("cross_bazi_\(i)", v.title + "·八字信号", v.bazi)
                add("cross_ziwei_\(i)", v.title + "·紫微信号", v.ziwei)
            }
        } else { return nil }
        return build()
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

    func inputsChanged() {
        cancel()
        result = nil
        notice = ""
    }

    func refreshAfterRestore(_ people: [Person]) {
        inputsChanged()
        reconcile(people)
        reloadHistory()
    }

    private func reloadHistory() {
        history = []
        guard let id = selectedID else { return }
        do { history = try store.read(id) }
        catch { notice = "历史文件无法读取，原数据已保留；不会自动覆盖。" }
    }

    func submit(peopleStore: PeopleStore, input: LocalFactInput = LocalFactInput(), provider: (any LocalAIProvider)? = nil) {
        guard !busy else { return }
        let provider = provider ?? AppleLocalAIProvider()
        guard let id = selectedID, let person = peopleStore.people.first(where: { $0.id == id }),
              let snapshot = LocalMultiFactSource.snapshot(person, input: input) else {
            notice = "资料或所选口径无效。请核对人物、年份（1900–2100）、起局/出生时间（1902–2098）及必需经纬度。"
            return
        }
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (2...200).contains(q.count) else { notice = "问题须为 2–200 字。"; return }
        let rules = LocalFactRules.current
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
                        source = provider.displayName + " · 端侧筛选 · 事实原文"
                    } else {
                        source = "模型输出未通过白名单校验：仅展示本机盘面"
                    }
                } catch {
                    source = "端侧模型未完成：仅展示本机盘面"
                }
            }
            guard !Task.isCancelled, self.gate.accepts(ticket), self.selectedID == id,
                  peopleStore?.people.first(where: { $0.id == id }) == person,
                  LocalFactRules.current == rules, self.enabled == useModel else { return }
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
    @State private var expandedHistory: Set<String> = []
    @State private var clearOwner: UUID?
    @State private var input = LocalFactInput()
    @StateObject private var qwen = QwenModelState.shared
    @AppStorage("kanyu.localai.useQwen") private var useQwen = false
    @FocusState private var fieldFocused: Bool

    private var selection: Binding<UUID?> {
        Binding(get: { controller.selectedID }, set: { id in
            controller.select(id.flatMap { value in peopleStore.people.first { $0.id == value } })
        })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                    Text("本地智能问答".scriptConverted).font(.system(.title2, design: .serif)).bold().foregroundStyle(Ky.ink)
                    Text("本地试点 · 九类原生事实筛选".scriptConverted).font(.subheadline).foregroundStyle(Ky.sub)
                    Toggle("启用端侧 AI".scriptConverted, isOn: $controller.enabled).tint(Ky.qingdai).sensoryFeedback(.selection, trigger: controller.enabled)
                    Label(AppleLocalAIProvider().isAvailable ? "Apple Intelligence 可用".scriptConverted : "Apple Intelligence 暂不可用".scriptConverted, systemImage: "cpu")
                        .font(.callout).foregroundStyle(Ky.sub)
                    Picker("端侧模型".scriptConverted, selection: $useQwen) {
                        Text("Apple Intelligence").tag(false)
                        Text("Qwen 本地".scriptConverted).tag(true)
                    }.pickerStyle(.segmented).tint(Ky.qingdai)
                    .sensoryFeedback(.selection, trigger: useQwen)
                    .disabled(controller.busy || qwen.working)
                    Text("所选模型不可用时只展示原生盘面，不自动切换模型或联网推理。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                    QwenModelPanel(model: qwen, inferenceBusy: controller.busy)
                    Text("仅主动下载公开模型文件；问题、人物档案及事实包不上传旧问答服务器，不使用云模型。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                }.padding(KanyuV6.Metric.cardInset).background(Ky.card).clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous).strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline).allowsHitTesting(false))
                Picker("命主".scriptConverted, selection: selection) {
                    Text("请选择人物".scriptConverted).tag(nil as UUID?)
                    ForEach(peopleStore.people) { p in Text(p.name).tag(Optional(p.id)) }
                }.pickerStyle(.menu).tint(Ky.qingdai).sensoryFeedback(.selection, trigger: controller.selectedID)
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                    Picker("事实来源".scriptConverted, selection: $input.scope) {
                        ForEach(LocalFactScope.allCases) { scope in Text(scope.rawValue.scriptConverted).tag(scope) }
                    }
                    .pickerStyle(.menu).tint(Ky.qingdai).sensoryFeedback(.selection, trigger: input.scope)
                    if input.scope.usesYear {
                        TextField("公历年份（1900–2100）".scriptConverted, text: $input.year).keyboardType(.numberPad)
                            .focused($fieldFocused)
                            .kyFormField(focused: fieldFocused)
                        Text("年度传统分类，人物仅作为记录归属。".scriptConverted).font(.caption).foregroundStyle(Ky.sub)
                    }
                    if input.scope.usesEventTime {
                        DatePicker("起局钟表时间（北京）".scriptConverted, selection: $input.eventTime)
                            .environment(\.timeZone, TimeZone(secondsFromGMT: 8 * 3600)!)
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                            .datePickerStyle(.compact).tint(Ky.qingdai)
                            .sensoryFeedback(.selection, trigger: input.eventTime)
                        if input.scope == .qimen {
                            Toggle("真太阳时校正".scriptConverted, isOn: $input.qimenCorrectTime).tint(Ky.qingdai).sensoryFeedback(.selection, trigger: input.qimenCorrectTime)
                            Text("固定试点口径：拆补法 · 恒寄坤二 · 布暗干。".scriptConverted).font(.caption).foregroundStyle(Ky.sub)
                        }
                    }
                    if input.scope == .astro || input.scope == .meihua || (input.scope == .qimen && input.qimenCorrectTime) {
                        TextField("明确输入经度（东正西负）".scriptConverted, text: $input.longitude)
                            .keyboardType(.numbersAndPunctuation)
                            .focused($fieldFocused)
                            .kyFormField(focused: fieldFocused)
                    }
                    if input.scope == .astro {
                        TextField("明确输入纬度（北正南负）".scriptConverted, text: $input.latitude)
                            .keyboardType(.numbersAndPunctuation)
                            .focused($fieldFocused)
                            .kyFormField(focused: fieldFocused)
                        Text("沿用原星命近似算法，明确输入经纬度，不使用地点默认值。".scriptConverted).font(.caption).foregroundStyle(Ky.sub)
                    }
                }
                .padding(KanyuV6.Metric.cardInset).background(Ky.card).clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous))
                .disabled(controller.busy)
                Text("模型只筛选引擎已生成的盘面字段，显示原文而不是自由生成的断语。不能据此判断疾病、寿命、投资或其他现实结果。".scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
                TextField("例如：四柱与日主是什么".scriptConverted, text: $controller.question)
                    .focused($fieldFocused)
                    .submitLabel(.done)
                    .kyFormField(focused: fieldFocused)
                    .disabled(controller.busy)
                Text("问题须为 2–200 字，未选命主时不可提交。".scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
                HStack {
                    Button {
                        if useQwen {
                            controller.submit(peopleStore: peopleStore, input: input, provider: QwenLocalProvider())
                        } else {
                            controller.submit(peopleStore: peopleStore, input: input)
                        }
                    } label: {
                        Label(controller.enabled ? "筛选盘面事实".scriptConverted : "查看本机盘面".scriptConverted, systemImage: "sparkles")
                    }
                    .buttonStyle(.borderedProminent).tint(Ky.qingdai)
                    .disabled(controller.busy || controller.selectedID == nil || !(2...200).contains(controller.question.trimmingCharacters(in: .whitespacesAndNewlines).count))
                    if controller.busy {
                        Button("取消".scriptConverted) { controller.cancel() }.buttonStyle(.bordered).tint(Ky.qingdai)
                    }
                }
                if controller.busy { KyLoadingState(title: "正在处理本机盘面…") }
                if !controller.notice.isEmpty {
                    Text(controller.notice.scriptConverted)
                        .font(KanyuV6.Typography.rowDetail).foregroundStyle(Ky.sub)
                        .lineSpacing(KanyuV6.Typography.calloutLineSpacing)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let record = controller.result { recordCard(record) }

                historyCard
            }.padding(KanyuV6.Metric.pageInset)
        }
        .background(Ky.bg)
        .navigationTitle("本地智能问答".scriptConverted)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ky.bg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完成".scriptConverted) { fieldFocused = false }.foregroundStyle(Ky.qingdai)
            }
        }
        .onAppear { controller.reconcile(peopleStore.people) }
        .task { await qwen.refresh() }
        .onChange(of: useQwen) { _, _ in controller.inputsChanged() }
        .onChange(of: peopleStore.people) { _, people in controller.reconcile(people) }
        .onChange(of: input) { _, _ in controller.inputsChanged() }
        .onChange(of: scenePhase) { _, phase in if phase != .active { controller.cancel(); qwen.cancel() } }
        // 长推理/模型下载防自动锁屏：锁屏触发 scenePhase 取消，任务结束或离页即恢复
        .onChange(of: controller.busy || qwen.working) { _, active in UIApplication.shared.isIdleTimerDisabled = active }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false; controller.cancel(); qwen.cancel() }
    }

    // 历史卡（734 抽出：body 表达式过大，历史卡内联致 type-check 超时，同 725/726 先例）
        private var historyCard: some View {
            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
            Toggle("保存当前人物问答记录".scriptConverted, isOn: $controller.keepHistory).tint(Ky.qingdai).sensoryFeedback(.selection, trigger: controller.keepHistory)
            Text("默认不保存新记录。新历史按 UUID 分开，可在本地备份页主动选择加入 ZIP；不加入 App 的 iCloud 同步。".scriptConverted)
                .font(.caption).foregroundStyle(Ky.sub)
            if controller.hasLegacyHistory {
                Text("旧版全局问答已原样保留；因归属未知，不在人物历史中显示或自动迁移。".scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
            }
            if controller.selectedID != nil {
                Button("清除当前人物的新历史".scriptConverted, role: .destructive) {
                    clearOwner = controller.selectedID
                    showClear = true
                }
                    .confirmationDialog("清除当前人物的新历史？".scriptConverted, isPresented: $showClear, titleVisibility: .visible) {
                        Button("清除".scriptConverted, role: .destructive) { KyV6.warning(); controller.clearHistory(expectedOwnerID: clearOwner) }
                        Button("取消".scriptConverted, role: .cancel) {}
                    }
            }
            ForEach(controller.history) { record in
                DisclosureGroup(record.question, isExpanded: $expandedHistory.kyDisclosure(record.id.uuidString)) { recordCard(record) }.tint(Ky.qingdai)
            }
        }.padding(KanyuV6.Metric.cardInset).background(Ky.card).clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous).strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline).allowsHitTesting(false))
    }

    private func recordCard(_ r: LocalAIHistoryRecord) -> some View {
        VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
            Text(r.source.scriptConverted).font(.headline).foregroundStyle(Ky.qingdai)
            Text(r.rule).font(.caption).foregroundStyle(Ky.sub).lineSpacing(KanyuV6.Typography.captionLineSpacing)
            Text(r.capturedAt, style: .date).font(.caption).foregroundStyle(Ky.sub).monospacedDigit().lineLimit(1).minimumScaleFactor(KanyuV6.Metric.minimumScaleFactor)
            if r.facts.isEmpty {
                Text("盘上无据：当前试点未匹配可展示的字段。".scriptConverted)
                    .font(KanyuV6.Typography.rowDetail).foregroundStyle(Ky.sub)
                    .lineSpacing(KanyuV6.Typography.calloutLineSpacing)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(r.facts) { f in
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                    Text(f.title).font(.caption).fontWeight(.semibold).foregroundStyle(Ky.sub)
                    Text(f.value).font(.body).foregroundStyle(Ky.ink).lineSpacing(KanyuV6.Typography.bodyLineSpacing).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
            .padding(KanyuV6.Metric.cardInset).background(Ky.card).clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous).strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline).allowsHitTesting(false))
    }
}
