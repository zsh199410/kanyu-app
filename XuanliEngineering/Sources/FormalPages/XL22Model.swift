import SwiftUI
import Foundation

@MainActor final class XL22Model: ObservableObject {
    let store: XLDataStore
    @Published private(set) var profiles: [XLProfile] = []
    @Published private(set) var owner: UUID?
    @Published private(set) var birth: XL22Birth?
    @Published private(set) var bazi: BaziChart?
    @Published private(set) var ziwei: ZiweiChart?
    @Published private(set) var qimenInput: XL22QimenInput?
    @Published private(set) var qimen: XL22QimenResult?
    @Published private(set) var kanyuInput: XL22KanyuInput?
    @Published private(set) var kanyu: XL22KanyuResult?
    @Published private(set) var page: XL14Page = .home
    @Published private(set) var error: String?
    @Published private(set) var busy = false
    private var generation = UUID()
    private let selectionKey = "xl22.selectedOwner"
    private let preferences: UserDefaults
    init(store: XLDataStore, preferences: UserDefaults = .standard) {
        self.store = store; self.preferences = preferences
        self.page = preferences.string(forKey:"xl22.selectedPage").flatMap(XL14Page.init(rawValue:)) ?? .home
    }
    static func make() -> XL22Model {
        // UI automation uses a separate sandbox and preference suite, never real user records.
        let testing = ProcessInfo.processInfo.arguments.contains("--xl22-ui-test")
        let root = URL.applicationSupportDirectory.appendingPathComponent(testing ? "XL22UITestData" : "XLPrivateData")
        let prefs = testing ? UserDefaults(suiteName:"xl22.ui.test")! : .standard
        if testing && ProcessInfo.processInfo.arguments.contains("--xl22-reset") {
            try? FileManager.default.removeItem(at:root)
            prefs.removePersistentDomain(forName:"xl22.ui.test")
        }
        return XL22Model(store: XLDataStore(root:root),preferences:prefs)
    }
    func setPage(_ newPage:XL14Page){page=newPage;preferences.set(newPage.rawValue,forKey:"xl22.selectedPage")}
    var current: XLProfile? { profiles.first { $0.id == owner } }
    func restore() async {
        do {
            profiles = try await store.profiles()
            let id=preferences.string(forKey:selectionKey).flatMap(UUID.init(uuidString:))
            await select(id.flatMap { candidate in profiles.contains(where:{$0.id==candidate}) ? candidate : nil } ?? profiles.first?.id)
        } catch { self.error=error.localizedDescription }
    }
    func select(_ id: UUID?) async {
        let ticket=UUID();generation=ticket
        owner=id;birth=nil;bazi=nil;ziwei=nil;qimenInput=nil;qimen=nil;kanyuInput=nil;kanyu=nil;error=nil;busy=id != nil
        if let id { preferences.set(id.uuidString,forKey:selectionKey) } else { preferences.removeObject(forKey:selectionKey) }
        guard let id else { busy=false;return }
        defer { if generation==ticket {busy=false} }
        do {
            let row=try await store.birth(owner:id)
            guard generation==ticket else {return}
            birth=row
            if let row { bazi=Self.compute(row);ziwei=ZiweiEngine.chart(clock:row.clock,gender:row.gender,longitude:row.longitude) }
            let q=try await store.qimenInput(owner:id)
            guard generation==ticket else{return}
            qimenInput=q
            if let q {qimen=XL22QimenResult.compute(q)}
            let k=try await store.kanyuInput(owner:id)
            guard generation==ticket else{return}
            kanyuInput=k
            if let k {kanyu=XL22KanyuResult.compute(k)}
        } catch {if generation==ticket {self.error=error.localizedDescription}}
    }
    func create(name:String) async -> Bool {
        do { let p=try await store.createProfile(name:name);profiles=try await store.profiles();await select(p.id);return true }
        catch { self.error=error.localizedDescription;return false }
    }
    func save(_ row:XL22Birth) async -> Bool {
        guard row.owner==owner else {return false}
        let ticket=generation
        do {
            try await store.saveBirth(row,owner:row.owner)
            guard ticket==generation,owner==row.owner else {return false}
            await select(row.owner);return true
        } catch { if ticket==generation {self.error=error.localizedDescription};return false }
    }
    func saveQimen(_ row:XL22QimenInput) async ->Bool{
        guard row.owner==owner,row.valid else{return false}
        let ticket=generation
        guard let result=XL22QimenResult.compute(row) else{self.error="此时间未取得有效奇门盘";return false}
        do{
            try await store.saveQimen(row,owner:row.owner)
            guard ticket==generation,owner==row.owner else{return false}
            qimenInput=row;qimen=result;self.error=nil;return true
        }catch{if ticket==generation{self.error=error.localizedDescription};return false}
    }
    func saveKanyu(_ row:XL22KanyuInput) async ->Bool{
        guard row.owner==owner,row.valid else{return false}
        let ticket=generation
        guard let result=XL22KanyuResult.compute(row) else{self.error="无法取得有效真北方向或堪舆盘";return false}
        do{
            try await store.saveKanyu(row,owner:row.owner)
            guard ticket==generation,owner==row.owner else{return false}
            kanyuInput=row;kanyu=result;self.error=nil;return true
        }catch{if ticket==generation{self.error=error.localizedDescription};return false}
    }
    static func compute(_ row:XL22Birth) -> BaziChart {
        BaziEngine.paipan(clock:row.clock,gender:row.gender,longitude:row.longitude)
    }
    static func parseClock(_ text:String)->Date? {
        let f=DateFormatter();f.locale=Locale(identifier:"en_US_POSIX")
        f.calendar=Calendar(identifier:.gregorian);f.timeZone=TimeZone(secondsFromGMT:28800)
        f.dateFormat="yyyy-MM-dd HH:mm";f.isLenient=false
        guard let d=f.date(from:text),f.string(from:d)==text else{return nil};return d
    }
    static func clockText(_ date:Date)->String {
        let f=DateFormatter();f.locale=Locale(identifier:"en_US_POSIX")
        f.calendar=Calendar(identifier:.gregorian);f.timeZone=TimeZone(secondsFromGMT:28800);f.dateFormat="yyyy-MM-dd HH:mm"
        return f.string(from:date)
    }
}

// Local-only boundary. No default simulated provider, no automatic network fallback.
protocol XL22LocalInterpreter {
    func interpret(prompt:String) async throws -> String
}
struct XL22AIRequest: Identifiable {
    let id=UUID()
    let owner:UUID
    let title:String
    let chart:String
}
struct XL22AISheet: View {
    let request:XL22AIRequest
    @Environment(\.dismiss) private var dismiss
    @State private var question=""
    @State private var prompt=""
    @State private var issue=""
    @State private var output=""
    @State private var work:Task<Void,Never>?
    var body:some View {
        NavigationStack {
            Form {
                Section("真实排盘摘要"){ Text(request.chart).textSelection(.enabled) }
                Section("本地AI接口"){
                    Text(XLSystemInference.available ? "系统本地模型可用；仅本地生成，不自动发送网络请求。" : "系统本地模型不可用；仍可生成提示词。自定义 GGUF 正式接入待验。").font(.footnote)
                    TextField("输入问题",text:$question).disabled(work != nil)
                    Button("生成本地提示词"){ do{prompt=try XLPrompt.build(question:question,chart:request.chart,sources:[]);issue=""}catch{issue=error.localizedDescription} }.disabled(work != nil)
                    Button("开始系统本地解读"){generate()}.disabled(work != nil || !XLSystemInference.available || question.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                    if work != nil {ProgressView("本地生成中");Button("取消"){work?.cancel()}}
                    if !prompt.isEmpty {Text(prompt).textSelection(.enabled)}
                    if !output.isEmpty {Text(output).textSelection(.enabled)}
                    if !issue.isEmpty {Text(issue)}
                }
            }.navigationTitle(request.title).toolbar{ToolbarItem(placement:.confirmationAction){Button("关闭"){dismiss()}}}
            .onDisappear{work?.cancel()}
        }
    }
    @MainActor private func generate(){
        guard work==nil,XLSystemInference.available else{return}
        let q=question,chart=request.chart
        output="";issue="正在本地生成"
        work=Task{@MainActor in
            defer{work=nil}
            do{
                let plan=try XL31CitationGuard.prepare(question:q,chart:chart)
                var draft=""
                try await XLSystemInference.generate(prompt:plan.prompt){draft=$0}
                try Task.checkCancellation()
                let result=try XL31CitationGuard.validate(draft,plan:plan)
                output=result.text;issue="完成 · 引用已核验"
            }catch{issue=Task.isCancelled ? "已取消，未展示未核验输出":"失败："+error.localizedDescription}
        }
    }
}
