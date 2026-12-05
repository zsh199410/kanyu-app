import SwiftUI
import UniformTypeIdentifiers

struct XLHistoryView: View {
    let store: XLDataStore
    @State private var profiles: [XLProfile] = []
    @State private var owner: UUID?
    @State private var records: [XLHistoryRecord] = []
    @State private var name = ""
    @State private var status = ""
    @State private var busy = false
    @State private var pendingDelete: XLHistoryRecord?
    var body: some View {
        Form {
            Section("人物档案（验证层，仅名称和UUID）") {
                TextField("档案名称", text: $name)
                Button("创建档案") { perform { let p = try await store.createProfile(name: name); name = ""; profiles = try await store.profiles(); owner = p.id } }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || busy)
                Picker("人物", selection: $owner) {
                    Text("请选择").tag(UUID?.none)
                    ForEach(profiles) { Text($0.name).tag(Optional($0.id)) }
                }.disabled(busy)
            }
            Section("本地问答记录") {
                if records.isEmpty { Text("当前档案暂无记录").foregroundStyle(.secondary) }
                ForEach(records) { record in
                    NavigationLink {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(record.question).font(.headline)
                                Text(record.createdAt, style: .date).font(.caption)
                                Text(record.answer).textSelection(.enabled)
                                ForEach(record.sourceIDs, id: \.self) { id in
                                    if let url = XLClassicsSeed.sourceURL(id: id) { Link(id, destination: url) }
                                    else { Text(id).font(.caption) }
                                }
                            }.padding()
                        }.navigationTitle("问答详情")
                    } label: {
                        VStack(alignment: .leading) {
                            Text(record.question).lineLimit(2)
                            Text(record.createdAt, style: .date).font(.caption)
                        }
                    }
                    Button("删除该问答", role: .destructive) { pendingDelete = record }.disabled(busy)
                }
            }
            if !status.isEmpty { Text(status).foregroundStyle(.secondary) }
        }
        .navigationTitle("人物与历史")
        .task { do { profiles = try await store.profiles() } catch { status = error.localizedDescription } }
        .task(id: owner) { await reload() }
        .confirmationDialog("确认删除本条问答？", isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }), presenting: pendingDelete) { record in
            Button("删除", role: .destructive) {
                guard owner == record.owner else { return }
                perform { try await store.removeRecord(id: record.id, owner: record.owner); await reload() }
            }
        }
    }
    @MainActor private func reload() async {
        let selected = owner
        records = []
        guard let selected else { return }
        do {
            let result = try await store.history(owner: selected)
            guard !Task.isCancelled, owner == selected else { return }
            records = result
        } catch { if owner == selected { status = error.localizedDescription } }
    }
    @MainActor private func perform(_ operation: @escaping @MainActor () async throws -> Void) {
        guard !busy else { return }; busy = true
        Task { @MainActor in
            defer { busy = false }
            do { try await operation(); status = "操作完成" }
            catch { status = error.localizedDescription }
        }
    }
}

struct XLClassicsView: View {
    let store: XLDataStore
    @State private var entries: [XLSource] = []
    @State private var query = ""
    @State private var status = ""
    @State private var busy = false
    @State private var seedConfirmation = false
    @State private var importer = false
    @State private var clearConfirmation = false
    @State private var pendingData: Data?
    var body: some View {
        Form {
            Section("来源与导入") {
                Text("内置原典仅3条，属于首批可追溯摘录，不是完整古籍库。用户JSON导入需自行确认权利及来源；导入会替换现有库。")
                    .font(.footnote)
                NavigationLink("旧库111篇／569条 · 隔离审查") { XL31ClassicsReviewView() }
                Button("安装首批原典摘录") { seedConfirmation = true }.disabled(busy)
                Button("导入合法 JSON 资料") { importer = true }.disabled(busy)
                Button("清空知识库", role: .destructive) { clearConfirmation = true }.disabled(busy)
            }
            Section("本地检索") {
                TextField("关键词", text: $query)
                Button("检索") { perform { entries = try await store.searchLibrary(query: query) } }.disabled(busy)
                Button("查看全部") { perform { entries = try await store.library() } }.disabled(busy)
                ForEach(entries) { source in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(source.title).font(.headline)
                        Text(source.excerpt).textSelection(.enabled)
                        Text(source.id).font(.caption)
                        if let url = XLClassicsSeed.sourceURL(id: source.id),
                           XLClassicsSeed.entries.contains(where: { $0.id == source.id && $0.title == source.title && $0.excerpt == source.excerpt }) {
                            Link("原典出处", destination: url)
                        } else { Text("用户导入，来源未经核验").font(.caption) }
                    }
                }
            }
            Text(status).font(.footnote)
        }.navigationTitle("古籍知识库")
        .task { do { entries = try await store.library() } catch { status = error.localizedDescription } }
        .confirmationDialog("替换知识库为3条原典？", isPresented: $seedConfirmation) {
            Button("确认替换") { replace(try? JSONEncoder().encode(XLClassicsSeed.entries)) }
        }
        .confirmationDialog("清空知识库？", isPresented: $clearConfirmation) {
            Button("确认清空", role: .destructive) { perform { try await store.clearLibrary(); entries = [] } }
        }
        .fileImporter(isPresented: $importer, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let v = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
                guard v.isRegularFile == true, let size = v.fileSize, size <= 16 * 1024 * 1024 else { throw XLDataError.capacity }
                pendingData = try Data(contentsOf: url)
            } catch { status = error.localizedDescription }
        }
        .confirmationDialog("确认来源合法，并替换当前知识库？", isPresented: Binding(get: { pendingData != nil }, set: { if !$0 { pendingData = nil } }), presenting: pendingData) { data in
            Button("确认导入") { replace(data) }
        }
    }
    @MainActor private func replace(_ data: Data?) {
        guard let data else { return }
        perform {
            _ = try await store.replaceLibrary(data: data)
            entries = try await store.library()
        }
    }
    @MainActor private func perform(_ operation: @escaping @MainActor () async throws -> Void) {
        guard !busy else { return }; busy = true
        Task { @MainActor in
            defer { busy = false }
            do { try await operation(); status = "操作完成，共显示\(entries.count)条" }
            catch { status = error.localizedDescription }
        }
    }
}
