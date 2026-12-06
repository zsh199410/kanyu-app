import SwiftUI

// The product has one selected local model. The old locked CPU harness
// remains available only through an explicit engineering launch argument;
// no unqualified model is presented as installed or ready for inference.
struct XL33SingleModelView:View {
    let navigationTitleText:String
    private var engineeringMode:Bool {
        ProcessInfo.processInfo.arguments.contains("--xl33-model-engineering")
    }
    var body:some View{
        if engineeringMode{
            XLModelManagerView(navigationTitleText:navigationTitleText)
        }else{
            Form{
                Section("唯一正式本地模型"){
                    Text("玄理阁 AI Pro").font(.headline)
                        .accessibilityIdentifier("xl33.model.name")
                    Text("Qwen3.5-2B · Q4_K_M").font(.subheadline)
                    Text("iPhone 16 Pro Max 专项适配")
                    Text("尚未完成专业微调及真机验收，不能运行。")
                        .font(.footnote).foregroundStyle(.secondary)
                        .accessibilityIdentifier("xl33.model.status")
                }
                Section("专业知识"){
                    Text("真实排盘由确定性引擎计算；AI 仅解释已验证的资料。")
                    Text("古籍原文经来源审核后接入本地知识库。")
                }
                Section("交付条件"){
                    Text("训练成品、独立评测、GGUF 校验、原生运行时及真机测试通过后才允许安装。")
                        .font(.footnote)
                    Text("未就绪时不自动改用其他模型或联网服务。")
                        .font(.footnote)
                }
            }.navigationTitle(navigationTitleText)
        }
    }
}
