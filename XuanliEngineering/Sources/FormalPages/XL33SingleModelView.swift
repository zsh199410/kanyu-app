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
                    Text("原版模型＋离线知识库；无需等待微调。原生运行时及真机验收尚未完成。")
                        .font(.footnote).foregroundStyle(.secondary)
                        .accessibilityIdentifier("xl33.model.status")
                }
                Section("专业知识"){
                    Text("真实排盘由确定性引擎计算；AI 仅解释已验证的资料。")
                    Text("本地可检索已核验原文 "+String(XLClassicsSeed.entries.count)+" 条；待审核古籍不参与生成。")
                    Text("离线检索可先使用，不依赖 GPU 或模型下载。")
                }
                Section("交付条件"){
                    Text("原版 GGUF 来源与完整性、知识库评测、原生运行时及真机测试仍须通过。微调不再阻塞首版。")
                        .font(.footnote)
                    Text("未就绪时不自动改用其他模型或联网服务。")
                        .font(.footnote)
                }
            }.navigationTitle(navigationTitleText)
        }
    }
}
