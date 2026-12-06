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
private struct XL22NativeGGUFProbe:View{
    private static let digest="2e8040ceae7815abe0dcb3540b9995eaa1fa0d2ca9e797d0a635ae4433c68c2d"
    private static let prompt="<|im_start|>user\nWrite a short sentence about the moon.<|im_end|>\n<|im_start|>assistant\n"
    @State private var importer=false
    @State private var work:Task<XL20NativeReceipt,Error>?
    @State private var result:XL20NativeReceipt?
    @State private var status="等待选择锁定的 CPU 测试模型"
    var body:some View{
        VStack(alignment:.leading,spacing:8){
            Text("已链接原生 GGUF CPU 框架").font(.headline)
            Text("仅支持已验候选 SmolLM2-135M-Instruct-Q4_K_M.gguf；完整 SHA256 必须匹配。此测试不读取任何命主资料，不验证中文命理解读质量。").font(.footnote)
            Text(Self.digest).font(.caption2).textSelection(.enabled)
            Button("选择锁定模型并运行真实推理"){importer=true}.disabled(work != nil)
                .accessibilityIdentifier("xl22.gguf.smoke")
            if work != nil{ProgressView();Button("取消"){work?.cancel()}}
            Text(status).font(.caption).accessibilityIdentifier("xl22.gguf.status")
            if let result{
                Text(result.output).font(.subheadline).textSelection(.enabled)
                Text("Token：\(result.tokens) · 耗时：\(result.seconds,format:.number.precision(.fractionLength(2))) 秒").font(.caption)
                Text("峰值 RSS：\(Double(result.processPeakRSSBytes)/1048576,format:.number.precision(.fractionLength(1))) MiB").font(.caption)
                Text("预算来源："+result.budgetSource).font(.caption2)
            }
        }.fileImporter(isPresented:$importer,allowedContentTypes:[.data],allowsMultipleSelection:false){selection in
            do{if let url=try selection.get().first{start(url)}}catch{status=error.localizedDescription}
        }.onDisappear{work?.cancel()}
    }
    @MainActor private func start(_ url:URL){
        guard work==nil else{return}
        result=nil;status="校验文件并运行原生 CPU 推理"
        let digest=Self.digest,prompt=Self.prompt
        let worker=Task.detached(priority:.userInitiated){
            let access=url.startAccessingSecurityScopedResource()
            defer{if access{url.stopAccessingSecurityScopedResource()}}
            try Task.checkCancellation()
            let session=try XL20NativeSession()
            try session.load(url:url,expectedSHA256:digest)
            defer{try? session.unload()}
            try Task.checkCancellation()
            let receipt=try session.generate(prompt:prompt,shouldCancel:{Task.isCancelled})
            try Task.checkCancellation()
            return receipt
        }
        work=worker
        Task{@MainActor in
            defer{work=nil}
            do{let receipt=try await worker.value;guard !worker.isCancelled else{status="已取消";return}
                result=receipt;status="原生推理完成；中文质量和正式设备整合待验"
            }catch{
                if worker.isCancelled{status="已取消"}
                else if let error=error as? XL20NativeError{status="原生错误码："+String(error.code)}
                else{status=error.localizedDescription}
            }
        }
    }
}
#endif
