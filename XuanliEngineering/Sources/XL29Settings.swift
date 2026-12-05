import SwiftUI
import Foundation

// No network request or update installation is performed until a signed update
// channel is approved. Bundle values describe the actual running build only.
struct XL29BuildIdentity:Equatable {
    let name:String
    let version:String
    let build:String
    let bundleID:String
    init(bundle:Bundle = .main) {
        self.init(info:bundle.infoDictionary ?? [:],bundleID:bundle.bundleIdentifier)
    }
    init(info:[String:Any],bundleID:String?) {
        name=(info["CFBundleDisplayName"] as? String) ?? (info["CFBundleName"] as? String) ?? "玄理阁"
        version=(info["CFBundleShortVersionString"] as? String) ?? "未登记"
        build=(info["CFBundleVersion"] as? String) ?? "未登记"
        self.bundleID=bundleID ?? "未登记"
    }
}
enum XL29UpdateAvailability {
    static let status="更新服务尚未配置"
    static let detail="当前未接入经验证的更新渠道。此页面不会联网查询、下载或安装更新。"
}
struct XL29SettingsView:View {
    private let identity:XL29BuildIdentity
    @Environment(\.dismiss) private var dismiss
    @State private var showUpdateStatus=false
    init(identity:XL29BuildIdentity = .init()) {self.identity=identity}
    var body:some View {
        NavigationStack {
            Form {
                Section("关于") {
                    LabeledContent("应用",value:identity.name)
                    LabeledContent("版本",value:identity.version)
                    LabeledContent("构建",value:identity.build)
                    LabeledContent("Bundle ID",value:identity.bundleID)
                }
                Section("隐私说明") {
                    Text("人物档案、排盘输入和本地问答应按实际存储及模型设置处理。启用网络模型前须明确确认发送内容与目标服务。")
                    Text("本页不访问人物资料、不发送网络请求。完整发布版隐私政策尚待审查。").font(.footnote)
                }
                Section("更新") {
                    Button("查看更新状态") {showUpdateStatus=true}
                        .accessibilityIdentifier("xl29.settings.update")
                    Text(XL29UpdateAvailability.status).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置").toolbar {ToolbarItem(placement:.cancellationAction){Button("关闭"){dismiss()}}}
            .alert(XL29UpdateAvailability.status,isPresented:$showUpdateStatus){Button("确定",role:.cancel){}} message:{Text(XL29UpdateAvailability.detail)}
        }
    }
}
