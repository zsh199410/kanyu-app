import SwiftUI
import UniformTypeIdentifiers

// Runtime qualification is independent of model archive validation or Chinese
// interpretation quality. No chart/person data is passed to this smoke test.
struct XL22GGUFProbeView:View{
    var body:some View{
        #if canImport(XLNativeGGUF)
        XL22NativeGGUFProbe()
        #else
        Text("此构建未链接原生 GGUF 框架；无法运行本地推理。").font(.footnote)
        #endif
    }
}
#if canImport(XLNativeGGUF)
private struct XL22GGUFProbeReceipt {
    let native:XL20NativeReceipt
    let verifiedLoadSeconds:Double
    let firstOutputSeconds:Double?
    let unloadSeconds:Double
}
private enum XL22ProbeModel:String,CaseIterable,Identifiable {
    case lockedEnglish, experimentalChinese
    var id:String{rawValue}
    var label:String{switch self{
        case .lockedEnglish:return "锁定英文基准"
        case .experimentalChinese:return "中文实验候选"
    }}
    var filename:String{switch self{
        case .lockedEnglish:return "SmolLM2-135M-Instruct-Q4_K_M.gguf"
        case .experimentalChinese:return "qwen2.5-0.5b-instruct-q4_k_m.gguf"
    }}
    var digest:String{switch self{
        case .lockedEnglish:return "2e8040ceae7815abe0dcb3540b9995eaa1fa0d2ca9e797d0a635ae4433c68c2d"
        case .experimentalChinese:return "74a4da8c9fdbcd15bd1f6d01d621410d31c6fc00986f5eb687824e7b93d7a9db"
    }}
    var expectedSize:Int?{self == .experimentalChinese ? 491400032:nil}
    var prompt:String{switch self{
        case .lockedEnglish:return "<|im_start|>user\nWrite a short sentence about the moon.<|im_end|>\n<|im_start|>assistant\n"
        case .experimentalChinese:return "<|im_start|>system\n你是简洁的中文助手。<|im_end|>\n<|im_start|>user\n请用一句简短的中文描述月亮。<|im_end|>\n<|im_start|>assistant\n"
    }}
}
private struct XL22NativeGGUFProbe:View{
    @State private var selected:XL22ProbeModel = .lockedEnglish
    @State private var attempted:XL22ProbeModel = .lockedEnglish
    @State private var importer=false
    @State private var work:Task<XL22GGUFProbeReceipt,Error>?
    @State private var result:XL22GGUFProbeReceipt?
    @State private var status="等待选择锁定的 CPU 测试模型"
    var body:some View{
        VStack(alignment:.leading,spacing:8){
            Text("已链接原生 GGUF CPU 框架").font(.headline)
            Picker("专项模型",selection:$selected){
                ForEach(XL22ProbeModel.allCases){model in Text(model.label).tag(model)}
            }.disabled(work != nil)
            Text(selected.filename).font(.footnote)
            Text(selected.digest).font(.caption2).textSelection(.enabled)
            if selected == .experimentalChinese{
                Text("Qwen 官方实验候选 · 491400032 字节 · Apache-2.0（发布方标注）；尚无运行时或中文质量验收。").font(.caption)
                Link("查看发布方固定版本",destination:URL(string:"https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/blob/df5bf01389a39c743ab467d734bf501681e041c5/qwen2.5-0.5b-instruct-q4_k_m.gguf")!)
            }
            Text("仅手动选取文件，完整 SHA256 必须匹配；不读取任何命主资料，不验证命理解读质量。沿用 768 MiB 最大内存预算。").font(.footnote)
            Button("选择专项模型并运行真实推理"){attempted=selected;importer=true}.disabled(work != nil)
                .accessibilityIdentifier("xl22.gguf.smoke")
            if work != nil{ProgressView();Button("取消"){work?.cancel()}}
            Text(status).font(.caption).accessibilityIdentifier("xl22.gguf.status")
            if let result{
                Text("测试模型："+attempted.filename).font(.caption2)
                Text(result.native.output).font(.subheadline).textSelection(.enabled)
                Text("校验及加载：\(result.verifiedLoadSeconds,format:.number.precision(.fractionLength(2))) 秒").font(.caption)
                if let first=result.firstOutputSeconds{
                    Text("首段非空输出：\(first,format:.number.precision(.fractionLength(2))) 秒").font(.caption)
                }else{Text("首段输出时间未记录").font(.caption)}
                Text("Token：\(result.native.tokens) · 生成耗时：\(result.native.seconds,format:.number.precision(.fractionLength(2))) 秒").font(.caption)
                if result.native.seconds>0{
                    Text("平均生成速率（含首段等待）：\(Double(result.native.tokens)/result.native.seconds,format:.number.precision(.fractionLength(2))) token/s").font(.caption)
                }
                Text("进程历史峰值 RSS：\(Double(result.native.processPeakRSSBytes)/1048576,format:.number.precision(.fractionLength(1))) MiB").font(.caption)
                Text("加载前可用预算：\(Double(result.native.availableBeforeBytes)/1048576,format:.number.precision(.fractionLength(1))) MiB").font(.caption)
                Text("实际预算上限：\(Double(result.native.budgetBytes)/1048576,format:.number.precision(.fractionLength(1))) MiB").font(.caption)
                Text("预算来源："+result.native.budgetSource).font(.caption2)
                Text("原生卸载返回成功：\(result.unloadSeconds,format:.number.precision(.fractionLength(3))) 秒；不代表进程 RSS 已回落。").font(.caption)
                Text("首段输出按首次非空原生回调计时，不等于精确首 token。").font(.caption2)
            }
        }.fileImporter(isPresented:$importer,allowedContentTypes:[.data],allowsMultipleSelection:false){selection in
            do{if let url=try selection.get().first{start(url)}}catch{status=error.localizedDescription}
        }.onChange(of:selected){_,_ in result=nil;status="等待选择专项模型"}
         .onDisappear{work?.cancel()}
    }
    @MainActor private func start(_ url:URL){
        guard work==nil else{return}
        result=nil;status="校验文件并运行原生 CPU 推理"
        let model=attempted,digest=model.digest,prompt=model.prompt
        let worker=Task.detached(priority:.userInitiated){
            let access=url.startAccessingSecurityScopedResource()
            defer{if access{url.stopAccessingSecurityScopedResource()}}
            try Task.checkCancellation()
            if let expected=model.expectedSize{
                let values=try url.resourceValues(forKeys:[.fileSizeKey])
                guard values.fileSize==expected else{throw CocoaError(.fileReadCorruptFile)}
            }
            let session=try XL20NativeSession()
            let loadStart=ProcessInfo.processInfo.systemUptime
            try session.load(url:url,expectedSHA256:digest)
            let loadSeconds=ProcessInfo.processInfo.systemUptime-loadStart
            var unloaded=false
            defer{if !unloaded{try? session.unload()}}
            try Task.checkCancellation()
            let generationStart=ProcessInfo.processInfo.systemUptime
            var firstOutput:Double?
            let receipt=try session.generate(prompt:prompt,firstToken:{
                firstOutput=ProcessInfo.processInfo.systemUptime-generationStart
            },shouldCancel:{Task.isCancelled})
            try Task.checkCancellation()
            let unloadStart=ProcessInfo.processInfo.systemUptime
            try session.unload()
            unloaded=true
            let unloadSeconds=ProcessInfo.processInfo.systemUptime-unloadStart
            try Task.checkCancellation()
            return XL22GGUFProbeReceipt(native:receipt,verifiedLoadSeconds:loadSeconds,firstOutputSeconds:firstOutput,unloadSeconds:unloadSeconds)
        }
        work=worker
        Task{@MainActor in
            defer{work=nil}
            do{let receipt=try await worker.value;guard !worker.isCancelled else{status="已取消";return}
                result=receipt;status="原生推理及卸载返回成功；仅专项运行证据，中文质量和正式设备整合待验"
            }catch{
                if worker.isCancelled{status="已取消"}
                else if let error=error as? XL20NativeError{status="原生错误码："+String(error.code)}
                else{status=error.localizedDescription}
            }
        }
    }
}
#endif
