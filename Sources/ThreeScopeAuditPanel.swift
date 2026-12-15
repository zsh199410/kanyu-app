import SwiftUI

struct ThreeScopeAuditPanel: View {
    let rows: [ThreeScopeAudit.Row]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("三术证据核查").font(.headline).accessibilityAddTraits(.isHeader)
            Text("检查来源与字段是否齐备，不是命理准确率或吉凶评分。")
                .font(.caption).foregroundStyle(Ky.sub)
            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(row.title).font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(row.state.rawValue).font(.caption).foregroundStyle(Ky.qingdai)
                    }
                    Text(row.detail).font(.footnote)
                        .accessibilityLabel("\(row.title)，\(row.state.rawValue)。\(row.detail)")
                    if !row.evidenceIDs.isEmpty {
                        DisclosureGroup("引用字段") {
                            Text(row.evidenceIDs.joined(separator: " · "))
                                .font(.caption2).textSelection(.enabled)
                        }
                    }
                }
            }
        }.kyCard()
    }
}
