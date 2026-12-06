import SwiftUI
import UIKit
import PDFKit

// Explicit user export of real chart evidence; not the 12-page publication candidate.
struct XL22ChartReport:View{
    let owner:UUID
    let title:String
    let page:XL14Page
    let rows:[String]
    var actionTitle="生成资料报告 PDF"
    @State private var url:URL?
    @State private var status=""
    @State private var busy=false
    var body:some View{
        XL14Glass(page:page){
            VStack(alignment:.leading,spacing:8){
                XL14Action(actionTitle,symbol:"doc.richtext",page:page,enabled:!busy && !rows.isEmpty){export()}
                if let url{ShareLink(item:url){Label("分享当前命主报告",systemImage:"square.and.arrow.up")}}
                if !status.isEmpty{Text(status).font(.caption)}
                Text("仅导出当前排盘资料，不生成医疗、财富或吉凶评分。").font(.caption2)
            }
        }.onChange(of:rows){_,_ in clear()}
         .onChange(of:owner){_,_ in clear()}
         .onDisappear{clear()}
    }
    private func clear(){
        if let url{try? FileManager.default.removeItem(at:url)}
        url=nil;status=""
    }
    @MainActor private func export(){
        guard !busy else{return}
        clear();busy=true;defer{busy=false}
        do{
            url=try XL22ChartPDF.make(owner:owner,title:title,rows:rows)
            status="已生成并验证 PDF 文件"
        }catch{status=error.localizedDescription}
    }
}
enum XL22ChartPDF{
    enum Failure:Error,LocalizedError{
        case invalid
        var errorDescription:String?{"报告资料不合规或PDF验证失败"}
    }
    @MainActor static func make(owner:UUID,title:String,rows:[String])throws->URL{
        guard !title.isEmpty,title.utf8.count<=240,!rows.isEmpty,rows.count<=300,
              rows.allSatisfy({$0.utf8.count<=16000}),rows.reduce(0,{$0+$1.utf8.count})<=160000 else{throw Failure.invalid}
        let size=CGRect(x:0,y:0,width:595,height:842)
        let format=UIGraphicsPDFRendererFormat()
        format.documentInfo=[kCGPDFContextTitle as String:title]
        let renderer=UIGraphicsPDFRenderer(bounds:size,format:format)
        let url=FileManager.default.temporaryDirectory.appendingPathComponent("XL22-"+UUID().uuidString+".pdf")
        let ink=UIColor(red:0.14,green:0.27,blue:0.24,alpha:1)
        let gold=UIColor(red:0.68,green:0.54,blue:0.29,alpha:1)
        let headingStyle=NSMutableParagraphStyle()
        headingStyle.lineBreakMode = .byCharWrapping
        let head:[NSAttributedString.Key:Any]=[.font:UIFont.boldSystemFont(ofSize:19),.foregroundColor:ink,.paragraphStyle:headingStyle]
        let normal:[NSAttributedString.Key:Any]=[.font:UIFont.systemFont(ofSize:12),.foregroundColor:UIColor.black]
        let small:[NSAttributedString.Key:Any]=[.font:UIFont.systemFont(ofSize:9),.foregroundColor:UIColor.darkGray]
        var pages=0
        do{
            try renderer.writePDF(to:url){context in
                var y:CGFloat=0
                func begin(){
                    context.beginPage();pages+=1;y=42
                    let heading=title as NSString
                    let bounds=heading.boundingRect(with:CGSize(width:523,height:CGFloat.greatestFiniteMagnitude),
                        options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:head,context:nil)
                    let titleHeight=max(28,ceil(bounds.height)+5)
                    heading.draw(with:CGRect(x:36,y:y,width:523,height:titleHeight),
                        options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:head,context:nil)
                    y+=titleHeight
                    (("归属："+owner.uuidString) as NSString).draw(at:CGPoint(x:36,y:y),withAttributes:small)
                    y+=19
                    let cg=context.cgContext
                    cg.setFillColor(gold.cgColor)
                    cg.fill(CGRect(x:36,y:y,width:523,height:0.8))
                    y+=10
                    cg.fill(CGRect(x:36,y:791,width:523,height:0.8))
                    ("传统文化资料 · 非现实预测" as NSString).draw(at:CGPoint(x:36,y:800),withAttributes:small)
                    (String(pages) as NSString).draw(at:CGPoint(x:535,y:800),withAttributes:small)
                }
                begin()
                // Character-safe chunking keeps each measured block below a page.
                for row in rows.flatMap({$0.components(separatedBy:.newlines)}){
                    let chars=Array(row)
                    var offset=0
                    while offset<chars.count{
                        let end=min(offset+240,chars.count)
                        let text=String(chars[offset..<end]) as NSString
                        let rect=text.boundingRect(with:CGSize(width:523,height:CGFloat.greatestFiniteMagnitude),
                            options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:normal,context:nil)
                        let h=max(18,ceil(rect.height)+5)
                        if y+h>776{begin()}
                        text.draw(with:CGRect(x:36,y:y,width:523,height:h),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:normal,context:nil)
                        y+=h;offset=end
                    }
                    y+=4
                }
            }
            try FileManager.default.setAttributes([.protectionKey:FileProtectionType.complete],ofItemAtPath:url.path)
            guard let doc=PDFDocument(url:url),pages>0,doc.pageCount==pages,
                  (0..<pages).allSatisfy({doc.page(at:$0)?.string?.contains(owner.uuidString)==true}) else{throw Failure.invalid}
            return url
        }catch{try? FileManager.default.removeItem(at:url);throw error}
    }
}
