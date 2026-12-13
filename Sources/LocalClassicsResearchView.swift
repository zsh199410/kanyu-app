import SwiftUI

/// Uses only included lines already stored in ClassicsData. No generated quotations.
@MainActor
struct LocalClassicsResearchView: View {
    @State private var query = ""
    @State private var submitted = ""
    @State private var results: [ClassicEvidenceEntry] = []

    static let corpus: [ClassicEvidenceEntry] = ClassicsData.books.flatMap { book in
        book.chapters.filter { $0.status == "included" }.flatMap { chapter in
            chapter.lines.filter { !$0.orig.isEmpty }.map { line in
                ClassicEvidenceEntry(id: book.id + "/" + chapter.id + "/" + line.id,
                    book: book.title, chapter: chapter.no + " " + chapter.title,
                    source: chapter.source, lineNumber: line.n, original: line.orig,
                    paraphrase: line.baihua, note: line.note, sourceURL: book.sourceURL)
            }
        }
    }

    private var report: String {
        var lines: [String] = [
            "离线古籍检索报告",
            "本地库版本：" + ClassicsData.version,
            "检索词：" + submitted,
            "原文、既有白话疏解与校勘分开列示；文本相关性不代表规则适用或预测有效性。"
        ]
        for entry in results {
            let heading = "\(entry.book) · \(entry.chapter) · 第\(entry.lineNumber)句"
            let note = entry.note.isEmpty ? "本库未记录异文" : entry.note
            lines.append("")
            lines.append(heading)
            lines.append("出处：" + entry.source)
            lines.append("原文：" + entry.original)
            lines.append("既有白话：" + entry.paraphrase)
            lines.append("校勘：" + note)
            lines.append("来源链接：" + entry.sourceURL)
        }
        return lines.joined(separator: "\n")
    }

    private func search() {
        submitted = query.trimmingCharacters(in: .whitespacesAndNewlines)
        results = ClassicRetrievalIndex.search(submitted, entries: Self.corpus)
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                Text("离线古籍智库").font(KanyuV6.Typography.pageTitle)
                Text("现有本地库 \(ClassicsData.version) · \(Self.corpus.count) 条已收录原文。检索优先匹配原文，随后考虑篇名、白话和校勘；只查已收录篇目。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                VStack(alignment: .leading, spacing: 10) {
                    TextField("例如：月令 用神", text: $query)
                        .textFieldStyle(.roundedBorder).submitLabel(.search)
                        .onSubmit { search() }
                    Button("本机检索") { search() }.buttonStyle(KyPrimaryButton())
                    HStack {
                        ForEach(["月令", "格局", "用神", "调候"], id: \.self) { keyword in
                            Button(keyword) { query = keyword; search() }.buttonStyle(.bordered)
                        }
                    }
                }.kyCard()
                if !submitted.isEmpty {
                    Text("检索词：\(submitted) · 展示 \(results.count) 条匹配")
                        .font(.subheadline.weight(.semibold))
                    if results.isEmpty {
                        Text("本地库未命中或输入超限。可更换检索词；不会让 AI 补造缺失古籍。")
                            .font(.footnote).foregroundStyle(Ky.sub).kyCard()
                    } else {
                        AutoModuleAIPanel(title: "古籍检索 · " + submitted,
                            facts: results.map { entry in
                                LocalAIFact(id: entry.id, title: entry.source + " 第\(entry.lineNumber)句", value: entry.original)
                            },
                            rule: "仅原文检索结果 · 既有白话与校勘见下方",
                            reportEvidence: report)
                        ForEach(results) { entry in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(entry.book + " · " + entry.chapter).font(.headline)
                                Text(entry.source + " · 第\(entry.lineNumber)句").font(.caption).foregroundStyle(Ky.sub)
                                Text(entry.original).font(.body).textSelection(.enabled)
                                Text("命中字段：" + ClassicRetrievalIndex.hitFields(submitted, entry: entry).joined(separator: "、")
                                    + "（含同义扩展词；只查库内原文，未收录不补造）")
                                    .font(.caption).foregroundStyle(Ky.sub)
                                DisclosureGroup("既有白话与校勘") {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(entry.paraphrase).font(.footnote)
                                        if !entry.note.isEmpty { Text("校勘：" + entry.note).font(.caption) }
                                        Text(entry.sourceURL).font(.caption2).textSelection(.enabled)
                                    }.foregroundStyle(Ky.sub)
                                }
                            }.kyCard()
                        }
                        NavigationLink {
                            LocalEvidenceReportView(title: "古籍检索报告", report: report)
                        } label: { Label("导出本次完整检索依据", systemImage: "doc.text") }
                            .buttonStyle(KyPrimaryButton())
                    }
                }
                NavigationLink("浏览原古籍目录") { ClassicsView() }.buttonStyle(.bordered)
            }.padding(16).padding(.bottom, 60)
        }
        .background(Ky.bg)
        .navigationTitle("古籍智库").navigationBarTitleDisplayMode(.inline)
        .onChange(of: query) { _, newValue in
            if newValue.trimmingCharacters(in: .whitespacesAndNewlines) != submitted {
                results = []; submitted = ""
            }
        }
    }
}
