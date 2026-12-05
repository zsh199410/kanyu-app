import SwiftUI
import UIKit

private struct XL19RouteFile: Decodable {
    struct Route: Decodable, Identifiable {
        let id: String; let mode: String; let path: String?; let sha256: String?
        let max_art_pt_at_3x: [Double]?
    }
    let release_ready: Bool; let routes: [Route]
}
private struct XL19Approvals: Decodable { struct Record: Decodable { let id: String }; let approvals: [Record] }
struct XL19AssetStatus: View {
    @State private var routes: [XL19RouteFile.Route] = []
    @State private var loaded = false
    @State private var actualApprovals: Int?
    @State private var error: String?
    var body: some View {
        List {
            Section("素材验收，不代表运行时已批准") {
                if loaded {
                    Text("图片候选 \(routes.filter { $0.mode == "raster_candidate" }.count)")
                    Text("原生建议 \(routes.filter { $0.mode == "native_candidate" }.count)")
                    Text("仅归档 \(routes.filter { $0.mode == "archive_only" }.count)")
                    Text("已登记审批 \(actualApprovals.map(String.init) ?? "无法读取")")
                    Text("宋体字库：" + (UIFont(name: "NotoSerifCJKsc-Regular", size: 14) != nil ? "已加载" : "未加载"))
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            ForEach(routes) { route in
                VStack(alignment: .leading) {
                    Text(route.id).font(.caption)
                    Text(route.mode).font(.caption2)
                    if let sizes = route.max_art_pt_at_3x, sizes.count == 2 {
                        Text("3x最大图形尺寸 \(sizes[0], format: .number) × \(sizes[1], format: .number) pt").font(.caption2)
                    }
                }
            }
        }.navigationTitle("资源验收").task { load() }
    }
    private func load() {
        do {
            guard let url = Bundle.main.url(forResource: "runtime-routes", withExtension: "json"),
                  let approvals = Bundle.main.url(forResource: "approvals", withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
            let file = try JSONDecoder().decode(XL19RouteFile.self, from: Data(contentsOf: url))
            actualApprovals = try JSONDecoder().decode(XL19Approvals.self, from: Data(contentsOf: approvals)).approvals.count
            routes = file.routes; loaded = true
        } catch { self.error = "资源合同读取失败：" + error.localizedDescription }
    }
}
