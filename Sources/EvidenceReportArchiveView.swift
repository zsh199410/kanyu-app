import SwiftUI

@MainActor
struct EvidenceReportArchiveView: View {
    var ownerID: UUID? = nil
    @State private var items: [EvidenceReportArchive.Item] = []
    @State private var error = ""
    @State private var publicOnly = false

    static func store() throws -> EvidenceReportArchive {
        let root = try FileManager.default.url(for: .documentDirectory, in: .userDomainMask,
                                               appropriateFor: nil, create: true)
        return EvidenceReportArchive(root: root.appendingPathComponent("KanyuEvidenceReports", isDirectory: true))
    }

    private func refresh() {
        do {
            let scope: EvidenceReportArchive.Scope = ownerID.map { .owner($0) } ?? (publicOnly ? .unassigned : .all)
            items = try Self.store().scan(scope: scope)
            error = ""
        } catch {
            items = []
            self.error = "无法读取资料报告归档。"
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Text("资料报告归档").font(KanyuV6.Typography.pageTitle)
                Text("仅列出主动保存的资料 PDF；按命主 UUID 隔离，不并入旧版姓名归档。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                if ownerID == nil {
                    Toggle("仅公共古籍资料", isOn: $publicOnly)
                        .onChange(of: publicOnly) { _, _ in refresh() }
                }
                if !error.isEmpty { Text(error).foregroundStyle(Ky.cinnabar) }
                if items.isEmpty && error.isEmpty {
                    Text("暂无资料报告").foregroundStyle(Ky.sub).kyCard()
                }
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.record.title).font(.headline)
                        Text(item.record.createdAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption).foregroundStyle(Ky.sub)
                        Text(item.record.ownerID == nil ? "公共资料" : "命主专属资料")
                            .font(.caption2).foregroundStyle(Ky.sub)
                        ShareLink(item: item.pdfURL) { Label("分享 PDF", systemImage: "square.and.arrow.up") }
                            .buttonStyle(.bordered)
                    }.kyCard()
                }
            }.padding(16)
        }
        .background(Ky.bg)
        .navigationTitle("资料报告归档").navigationBarTitleDisplayMode(.inline)
        .onAppear { refresh() }
        .refreshable { refresh() }
    }
}
