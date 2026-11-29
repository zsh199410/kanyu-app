import SwiftUI
import UIKit

struct V3PromptRecord: Codable, Identifiable {
    let id: UUID
    let ownerID: UUID
    let createdAt: Date
    let topic: String
    var text: String
    var favorite: Bool
}
actor V3PromptFiles {
    static let shared = V3PromptFiles()
    private func file(_ ownerID: UUID) throws -> URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("V3PromptHistory", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent(ownerID.uuidString + ".json")
    }
    func records(_ ownerID: UUID) throws -> [V3PromptRecord] {
        let url = try file(ownerID)
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        let records = try JSONDecoder().decode([V3PromptRecord].self, from: Data(contentsOf: url))
        guard records.allSatisfy({ $0.ownerID == ownerID }) else { throw LockedPromptError.mixedProfiles }
        return records
    }
    func save(_ record: V3PromptRecord) throws {
        var values = try records(record.ownerID)
        values.removeAll { $0.id == record.id }; values.insert(record, at: 0)
        // Explicit bounded retention applies only to this new feature's own history.
        try JSONEncoder().encode(Array(values.prefix(100))).write(to: file(record.ownerID), options: [.atomic, .completeFileProtection])
    }
}
struct V3PromptCenter: View {
    @EnvironmentObject private var people: PeopleStore
    @EnvironmentObject private var router: V5Router
    @State private var sources: Set<String> = ["八字"]
    @State private var topic = "综合"
    @State private var style = "白话版"
    @State private var qimenDate = Date()
    @State private var text = ""
    @State private var context: Person?
    @State private var working = false
    @State private var message: String?
    @State private var records: [V3PromptRecord] = []
    @State private var generation: Task<Void, Never>?
    private var inputKey: String { sources.sorted().joined() + topic + style + String(qimenDate.timeIntervalSince1970) }
    private var valid: Bool { !working && !text.isEmpty && context != nil && context == people.currentPerson }
    var body: some View {
        V3Page(module: .home) {
            V3Brand(module: .home)
            V3Heading(title: "AI 智能解读中心")
            V3CurrentPersonCard()
            V3Panel {
                VStack(alignment: .leading, spacing: 12) {
                    Text("读取真实排盘结果").font(V5Typography.song(.headline, emphasis: true))
                    ForEach(["八字", "紫微", "奇门", "堪舆"], id: \.self) { source in
                        Toggle(source, isOn: Binding(get: { sources.contains(source) }, set: { if $0 { sources.insert(source) } else { sources.remove(source) } }))
                    }
                    if sources.contains("奇门") { DatePicker("本次奇门起局时间", selection: $qimenDate).environment(\.locale, Locale(identifier: "zh_CN")).environment(\.timeZone, TimeZone(secondsFromGMT: 28800)!) }
                    if sources.contains("堪舆") { Text("仅读取当前人物已保存的户型中心与手动朝向，不读取或发送户型图片。").font(.caption) }
                    Picker("解读主题", selection: $topic) { ForEach(["综合", "事业", "财富", "关系", "身心", "化解与改善"], id: \.self) { Text($0) } }
                    Picker("表达方式", selection: $style) { ForEach(["白话版", "专业版", "深度版", "化解建议版"], id: \.self) { Text($0) } }
                    Button(working ? "正在生成" : "本地生成提示词", action: generate).disabled(working || sources.isEmpty || people.currentPerson == nil).frame(minHeight: 48).accessibilityIdentifier("locked.ai.preview")
                }
            }
            V3Panel {
                VStack(alignment: .leading, spacing: 10) {
                    Text("隐私预览与编辑").font(V5Typography.song(.headline, emphasis: true))
                    Text("生成在本机完成，不联网。提示词不自动包含姓名、档案编号、生日或地址。你编辑后请再次核对，分享或粘贴到其他模型会离开本 App。").font(.caption)
                    TextEditor(text: $text).frame(minHeight: 240).scrollContentBackground(.hidden).accessibilityIdentifier("locked.ai.editor")
                    HStack {
                        Button("复制") { guard valid else { return }; UIPasteboard.general.string = text; message = "已复制当前预览文本" }.disabled(!valid).frame(minHeight: 48).accessibilityIdentifier("locked.ai.copy")
                        Spacer()
                        ShareLink(item: text) { Text("系统分享") }.disabled(!valid).frame(minHeight: 48)
                        Spacer()
                        Button("收藏", action: save).disabled(!valid).frame(minHeight: 48)
                    }
                }
            }
            V3Panel {
                VStack(alignment: .leading, spacing: 8) {
                    Text("内置 AI").font(V5Typography.song(.headline, emphasis: true))
                    Text("本地生成器不会伪造 AI 回复。ChatGPT、DeepSeek、Gemini、Claude 和兼容服务须在模型配置中设置，发送前必须核对正文并确认。").font(.caption)
                    Button("打开已有 AI 配置") { router.open(.settings) }.frame(minHeight: 48).accessibilityIdentifier("locked.ai.config")
                    Text("当前页面尚未接入模型发送接口。").font(.caption)
                }
            }
            if let message { Text(message).font(.footnote).accessibilityIdentifier("locked.ai.status") }
            V3Heading(title: "当前命主的收藏与历史")
            if records.isEmpty { Text("尚无本地记录").font(.caption) }
            ForEach(records) { record in
                Button {
                    guard let current = people.currentPerson, current.id == record.ownerID else { return }
                    generation?.cancel(); working = false; context = current; text = record.text
                } label: {
                    V3Panel { VStack(alignment: .leading, spacing: 5) { Text((record.favorite ? "收藏 · " : "") + record.topic); Text(record.createdAt.formatted(.dateTime.locale(Locale(identifier: "zh_CN")).year().month().day().hour().minute())).font(.caption) } }
                }.buttonStyle(.plain)
            }
            V3ModuleEntries(screen: "ai")
        }.navigationTitle("AI 智能解读")
            .onChange(of: inputKey) { _, _ in invalidate() }
            .onChange(of: people.currentPerson) { _, _ in invalidate(); records = [] }
            .task(id: people.currentPerson) { await loadHistory() }
            .onDisappear { generation?.cancel() }
    }
    private func invalidate() { generation?.cancel(); working = false; text = ""; context = nil; message = nil }
    private func generate() {
        guard let person = people.currentPerson, !sources.isEmpty else { return }
        let chosen = sources, selectedTopic = topic, selectedStyle = style, date = qimenDate
        generation?.cancel(); working = true; text = ""; context = nil; message = nil
        generation = Task { @MainActor in
            do {
                var snapshots: [LockedChartSnapshot] = []
                if chosen.contains("八字") {
                    let chart = await V3ChartWorker.shared.bazi(person)
                    try Task.checkCancellation()
                    snapshots.append(.init(profileID: person.id, source: "八字既有引擎", engineVersion: "709-preserved", facts: ["四柱":chart.pillars.joined(separator: " "), "藏干":chart.hideGan.map { $0.joined(separator: "、") }.joined(separator: "；"), "十神":chart.stemShiShen.joined(separator: "、"), "五行权重":zip(V3ElementRing.names, chart.wuxingPercents).map { "\($0.0) \(String(format: "%.1f", $0.1))%" }.joined(separator: "、"), "大运":chart.dayunGanZhi.joined(separator: "、")]))
                }
                if chosen.contains("紫微") {
                    let chart = await V3ChartWorker.shared.ziwei(person)
                    try Task.checkCancellation()
                    let palaces = chart.palaces.map { p in p.name + "宫：" + p.majors.map { $0.star + ($0.mutagen ?? "") }.joined(separator: "、") }.joined(separator: "；")
                    snapshots.append(.init(profileID: person.id, source: "紫微既有引擎", engineVersion: "709-preserved", facts: ["十二宫":palaces, "五行局":chart.juName]))
                }
                if chosen.contains("奇门") {
                    guard let chart = await V3ChartWorker.shared.qimen(date) else { throw LockedPromptError.noData }
                    let palaces = chart.palaces.sorted { $0.key < $1.key }.map { "\($0.key)宫：\($0.value.star ?? "无星")、\($0.value.door ?? "无门")、\($0.value.god ?? "无神")" }.joined(separator: "；")
                    snapshots.append(.init(profileID: person.id, source: "奇门既有引擎（本页所选时刻）", engineVersion: "709-preserved", facts: ["局式":"\(chart.yang ? "阳遁" : "阴遁")\(chart.ju)局", "九宫":palaces, "值符值使":chart.zhiFuStar + "、" + chart.zhiShiDoor]))
                }
                if chosen.contains("堪舆") {
                    let (plan, _) = try await V3FloorplanFiles.shared.load(person.id)
                    guard let angle = plan.orientation else { throw LockedPromptError.noData }
                    snapshots.append(.init(profileID: person.id, source: "当前人物已保存的手动标注", engineVersion: "V3-local", facts: ["手动朝向":"\(Int(angle))度", "户型中心":"横向\(plan.centerX)，纵向\(plan.centerY)"]))
                }
                try Task.checkCancellation()
                guard people.currentPerson == person else { throw LockedPromptError.mixedProfiles }
                let allowed: Set<String> = ["四柱", "藏干", "十神", "五行权重", "大运", "十二宫", "五行局", "局式", "九宫", "值符值使", "手动朝向", "户型中心"]
                text = try LockedPromptBuilder.build(profileID: person.id, topic: selectedTopic, style: selectedStyle, snapshots: snapshots, allowedKeys: allowed)
                context = person; working = false
            } catch is CancellationError { /* A newer input owns UI state. */ }
            catch { if people.currentPerson == person { message = "生成失败：所选数据缺失或人物已变更。请核对资料后重试。"; working = false } }
        }
    }
    private func save() {
        guard valid, let person = context else { return }
        let record = V3PromptRecord(id: UUID(), ownerID: person.id, createdAt: Date(), topic: topic, text: text, favorite: true)
        Task { @MainActor in
            do { try await V3PromptFiles.shared.save(record); guard people.currentPerson == person else { return }; message = "已收藏到当前人物"; await loadHistory() }
            catch { message = "收藏失败：\(error.localizedDescription)" }
        }
    }
    private func loadHistory() async {
        guard let person = people.currentPerson else { records = []; return }
        do { let values = try await V3PromptFiles.shared.records(person.id); guard !Task.isCancelled, people.currentPerson == person else { return }; records = values }
        catch { if !Task.isCancelled { message = "历史读取失败：\(error.localizedDescription)" } }
    }
}
struct V3ImprovementPage: View {
    @EnvironmentObject private var router: V5Router
    @State private var checked: Set<String> = []
    private let actions = ["五行文化参考", "检查居家采光、通风与通道", "把事业目标拆成可执行的小步骤", "与家人确认沟通时间和边界", "规律作息，按需寻求专业帮助", "传统择吉参考"]
    var body: some View {
        V3Page(module: .home) {
            V3Brand(module: .home); V3Heading(title: "化解与改善")
            Text("区分传统文化解释和现实生活建议。不保证改运、消灾、治病或获利。").font(.footnote)
            V3Panel { VStack(spacing: 10) { ForEach(actions, id: \.self) { action in Toggle(action, isOn: Binding(get: { checked.contains(action) }, set: { if $0 { checked.insert(action) } else { checked.remove(action) } })) } } }
            Button("阅读真实命盘的五行与专业解释") { router.open(.tool("interpret")) }.frame(minHeight: 48)
            Button("打开既有择吉工具") { router.open(.tool("zeji")) }.frame(minHeight: 48)
            Text("勾选状态仅为当前阅读会话，不代表建议已经执行或产生效果。").font(.caption)
        }.navigationTitle("化解与改善")
    }
}
