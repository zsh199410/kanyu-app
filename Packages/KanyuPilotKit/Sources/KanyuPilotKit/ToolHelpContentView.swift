#if canImport(SwiftUI)
import SwiftUI

/// Same native component in the package preview and the app; no store dependency.
public struct ToolHelpContentView: View {
    let title: String
    let description: String
    let notes: [String]
    public init(title: String, description: String, notes: [String]) {
        self.title = title
        self.description = description
        self.notes = notes
    }
    public var body: some View {
        List {
            Section { Text(description).font(.body).lineSpacing(5) }
            ForEach(Array(notes.enumerated()), id: \.offset) { index, note in
                Section {
                    Text(note).font(.body).lineSpacing(6).textSelection(.enabled)
                } header: {
                    Text(["使用前准备", "操作与阅读顺序", "如何理解结果与限制"][min(index, 2)])
                }
            }
        }
        .navigationTitle(title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

#if DEBUG
struct ToolHelpContentView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            ToolHelpContentView(title: "工具说明", description: "本地固定测试数据",
                notes: ["核对输入资料。", "查看实际盘面字段。", "不作为现实结果的保证。"])
        }
    }
}
#endif
#endif
