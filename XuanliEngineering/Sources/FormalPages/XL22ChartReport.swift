import SwiftUI
import UIKit
import PDFKit
import CryptoKit

// Explicit user export of real chart evidence; not the 12-page publication candidate.
struct XL22ChartReport:View{
    let owner:UUID
    let title:String
    let page:XL14Page
    let rows:[String]
    var actionTitle="生成资料报告 PDF"
    var poster:XL22ChartPosterSnapshot?=nil
    var kanyu:XL22KanyuPublicationSnapshot?=nil
    @State private var posterFiles:XL22ChartPoster.Files?
    @State private var url:URL?
    @State private var status=""
    @State private var busy=false
    var body:some View{
        XL14Glass(page:page){
            VStack(alignment:.leading,spacing:8){
                XL14Action(actionTitle,symbol:"doc.richtext",page:page,enabled:!busy && !rows.isEmpty){export()}
                if let url{ShareLink(item:url){Label("分享当前命主报告",systemImage:"square.and.arrow.up")}}
                if let poster {
                    XL14Action("生成高清命盘海报",symbol:"photo",page:page,enabled:!busy && poster.owner==owner){exportPoster(poster)}
                        .accessibilityIdentifier("xl22."+page.rawValue+".poster.export")
                }
                if let posterFiles,posterFiles.owner==owner {
                    ShareLink(item:posterFiles.png){Label("分享当前命主海报",systemImage:"square.and.arrow.up")}
                    ShareLink(item:posterFiles.manifest){Label("分享海报校验清单",systemImage:"list.bullet.rectangle")}
                }
                if !status.isEmpty{Text(status).font(.caption)}
                Text("仅导出当前排盘资料，不生成医疗、财富或吉凶评分。").font(.caption2)
            }
        }.onChange(of:rows){_,_ in clear()}
         .onChange(of:owner){_,_ in clear()}
         .onChange(of:poster){_,_ in clear()}
         .onChange(of:kanyu){_,_ in clear()}
         .onDisappear{clear()}
    }
    private func clear(){
        if let url{try? FileManager.default.removeItem(at:url)}
        if let posterFiles{try? FileManager.default.removeItem(at:posterFiles.png.deletingLastPathComponent())}
        posterFiles=nil;url=nil;status=""
    }
    @MainActor private func exportPoster(_ snapshot:XL22ChartPosterSnapshot){
        guard !busy else{return}
        clear();busy=true;defer{busy=false}
        do{
            posterFiles=try XL22ChartPoster.make(snapshot,expectedOwner:owner,root:FileManager.default.temporaryDirectory.appendingPathComponent("XL22ChartPosters",isDirectory:true))
            status="已生成并核验高清海报；视觉待审"
        }catch{status=error.localizedDescription}
    }
    @MainActor private func export(){
        guard !busy else{return}
        clear();busy=true;defer{busy=false}
        do{
            url=try XL22ChartPDF.make(owner:owner,title:title,rows:rows,kanyu:kanyu)
            status="已生成并验证 PDF 文件"
        }catch{status=error.localizedDescription}
    }
}
enum XL22ChartPDF{
    enum Failure:Error,LocalizedError{
        case invalid
        var errorDescription:String?{"报告资料不合规或PDF验证失败"}
    }
    @MainActor static func make(owner:UUID,title:String,rows:[String],kanyu:XL22KanyuPublicationSnapshot?=nil)throws->URL{
        if let kanyu{guard kanyu.owner==owner,kanyu.cells.count==9,kanyu.rows==rows else{throw Failure.invalid}}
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
                    if kanyu != nil{
                        let cg=context.cgContext
                        cg.setFillColor(UIColor(red:0.98,green:0.97,blue:0.93,alpha:1).cgColor);cg.fill(size)
                        cg.setStrokeColor(gold.cgColor);cg.setLineWidth(0.8);cg.stroke(CGRect(x:22,y:22,width:551,height:798))
                    }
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
                if let kanyu{
                    let cg=context.cgContext
                    let banner=CGRect(x:36,y:y,width:523,height:76)
                    cg.setFillColor(UIColor(red:0.88,green:0.92,blue:0.87,alpha:1).cgColor);cg.fill(banner)
                    cg.setStrokeColor(gold.cgColor);cg.setLineWidth(0.8);cg.stroke(banner)
                    (kanyu.summary as NSString).draw(at:CGPoint(x:48,y:y+8),withAttributes:head)
                    (kanyu.bearing as NSString).draw(at:CGPoint(x:48,y:y+41),withAttributes:normal)
                    y+=88
                    let w:CGFloat=169,h:CGFloat=58,gap:CGFloat=8
                    for (i,c) in kanyu.cells.enumerated(){
                        let r=CGRect(x:36+CGFloat(i%3)*(w+gap),y:y+CGFloat(i/3)*(h+gap),width:w,height:h)
                        cg.setFillColor(UIColor.white.cgColor);cg.fill(r)
                        cg.setStrokeColor(gold.cgColor);cg.stroke(r)
                        ((c.palace+"宫") as NSString).draw(at:CGPoint(x:r.minX+9,y:r.minY+6),withAttributes:normal)
                        (("运 "+c.base+"    山 "+c.mountain+"    向 "+c.face) as NSString).draw(at:CGPoint(x:r.minX+9,y:r.minY+26),withAttributes:normal)
                        (c.eight as NSString).draw(at:CGPoint(x:r.minX+9,y:r.minY+42),withAttributes:small)
                    }
                    y+=3*(h+gap)+12
                }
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
            if let kanyu{
                guard let raw=doc.string,!raw.contains("\u{FFFD}"),
                      !raw.unicodeScalars.contains(where:{(0x2E80...0x2EFF).contains($0.value) || (0x2F00...0x2FD5).contains($0.value)}) else{throw Failure.invalid}
                let flat=raw.filter{!$0.isWhitespace}
                guard kanyu.rows.allSatisfy({flat.contains($0.filter{!$0.isWhitespace})}) else{throw Failure.invalid}
            }
            return url
        }catch{try? FileManager.default.removeItem(at:url);throw error}
    }
}

// Independent export types; neither uses the Bazi poster or modifies engines.
// The snapshot is copied from the same current owner's chart and parameters.
struct XL22ChartPosterSnapshot:Codable,Equatable{
    struct Cell:Codable,Equatable{
        let id:String
        let title:String
        let lines:[String]
    }
    let owner:UUID
    let kind:String
    let title:String
    let summary:[String]
    let cells:[Cell]
    private init(owner:UUID,kind:String,title:String,summary:[String],cells:[Cell]){
        self.owner=owner;self.kind=kind;self.title=title;self.summary=summary;self.cells=cells
    }
    private static func time(_ date:Date)->String{
        let f=DateFormatter();f.locale=Locale(identifier:"en_US_POSIX")
        f.timeZone=TimeZone(secondsFromGMT:28800);f.dateFormat="yyyy-MM-dd HH:mm:ss"
        return f.string(from:date)+" UTC+8"
    }
    static func ziwei(owner:UUID,birth:XL22Birth?,chart:ZiweiChart)->Self?{
        guard let birth,birth.owner==owner,birth.valid,chart.palaces.count==12,
              Set(chart.palaces.map(\.branch)).count==12,
              chart.palaces.allSatisfy({ZiweiCore.DZ.indices.contains($0.branch)}),
              chart.palaces.indices.contains(chart.mingGong),chart.palaces.indices.contains(chart.shenGong) else{return nil}
        func stars(_ v:[(star:String,mutagen:String?)])->String{
            v.isEmpty ? "—":v.map{$0.star+($0.mutagen.map{"·"+$0} ?? "")}.joined(separator:"、")
        }
        let cells=chart.palaces.map{p in
            Cell(id:String(p.branch),title:p.name+" "+p.stem+String(ZiweiCore.DZ[p.branch])+(p.isBody ? " · 身":""),
                 lines:["主星："+stars(p.majors),"辅星："+stars(p.minors),
                        "大限："+p.decadal.map(String.init).joined(separator:"—")])
        }
        return Self(owner:owner,kind:"ziwei",title:"紫微斗数 · 本命十二宫",
                    summary:["生辰："+time(birth.clock),
                             chart.juName+" · 命宫 "+String(ZiweiCore.DZ[chart.mingGong])+" · 身宫 "+String(ZiweiCore.DZ[chart.shenGong]),
                             "十二宫按引擎顺序；— 表示该宫无表列星曜"],cells:cells)
    }
    static func qimen(owner:UUID,input:XL22QimenInput?,result:XL22QimenResult)->Self?{
        guard let input,input.owner==owner,input.valid,result.slots.map(\.id)==["4","9","2","3","5","7","8","1","6"] else{return nil}
        let day:Bool
        switch result{case .day:day=true;case .hour:day=false}
        func shown(_ value:String?,fallback:String="—")->String{
            guard let value,!value.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else{return fallback}
            return value
        }
        let cells=result.slots.map{s in
            let center=s.id=="5"
            let star=shown(s.star,fallback:center && !day ? "—（寄宫）":"—")
            let door=shown(s.door,fallback:center ? "—（中五无门）":"—")
            let god=day ? "不适用（日家）":shown(s.god,fallback:center ? "—（中五）":"—")
            let stemLabel=day ? "地盘干：":"干（天/地）："
            return Cell(id:s.id,title:s.title,lines:["星："+star,"门："+door,"神："+god,stemLabel+shown(s.stems)])
        }
        let method:String
        switch input.method{case "chaibu":method="拆补";case "zhiyun":method="置闰";case "rijia":method="日家";default:return nil}
        var summary=["起局："+time(input.clock),result.title+" · "+method,result.pillars.joined(separator:" · ")]
        if case .hour(let c)=result{
            summary.append(XL22QimenHeader(chart:c).summary);summary.append(XL22QimenHeader(chart:c).origin)
            summary.append("经度："+(input.longitude.map{String(format:"%.4f",$0)} ?? "未启用")+" · 寄宫："+input.jigong+" · 暗干设置："+(input.angan ? "已启用":"未启用"))
        }else if case .day(let c)=result{
            summary.append("节气："+c.jieqi+" · 农历："+c.lunarText)
            summary.append("日家法：无值符、值使、八神及天盘干")
            summary.append("旬首、旬空、遁干落宫与暗干设置：本引擎不适用")
            summary.append("经度："+(input.longitude.map{String(format:"%.4f",$0)} ?? "未启用")+" · 地盘干按日家局数")
        }
        return Self(owner:owner,kind:"qimen",title:"奇门遁甲 · 九宫盘",summary:summary,cells:cells)
    }
}
@MainActor enum XL22ChartPoster{
    struct Files{
        let owner:UUID
        let png:URL
        let manifest:URL
    }
    struct Receipt:Codable{
        let snapshot:XL22ChartPosterSnapshot
        let snapshotSHA256:String
        let pngSHA256:String
        let pixels:[Int]
        let visualApproved:Bool
    }
    private enum Failure:Error,LocalizedError{
        case invalid
        var errorDescription:String?{"命盘归属、字段、排版或海报文件校验失败"}
    }
    private static func hash(_ data:Data)->String{SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()}
    private struct Block{
        let text:String
        let rect:CGRect
        let attrs:[NSAttributedString.Key:Any]
        func draw(){(text as NSString).draw(with:rect,options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:attrs,context:nil)}
    }
    // Measure every field before painting. No truncation or fabricated filler.
    private static func measured(_ lines:[String],in rect:CGRect,size:CGFloat,minimum:CGFloat,bold:Bool=false,color:UIColor)throws->[Block]{
        for n in stride(from:size,through:minimum,by:-0.5){
            guard let font=UIFont(name:bold ? "NotoSerifCJKsc-SemiBold":"NotoSerifCJKsc-Regular",size:n) else{throw Failure.invalid}
            let style=NSMutableParagraphStyle();style.lineBreakMode = .byCharWrapping;style.lineSpacing=1
            let attrs:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:color,.paragraphStyle:style]
            var y=rect.minY,blocks=[Block](),fits=true
            for line in lines{
                let h=ceil((line as NSString).boundingRect(with:CGSize(width:rect.width,height:.greatestFiniteMagnitude),
                    options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:attrs,context:nil).height)+2
                if !h.isFinite || h<=0 || y+h>rect.maxY{fits=false;break}
                blocks.append(Block(text:line,rect:CGRect(x:rect.minX,y:y,width:rect.width,height:h),attrs:attrs));y+=h+1
            }
            if fits{return blocks}
        }
        throw Failure.invalid
    }
    static func make(_ snap:XL22ChartPosterSnapshot,expectedOwner:UUID,root:URL)throws->Files{
        let ziwei=snap.kind=="ziwei"
        guard snap.owner==expectedOwner,(ziwei || snap.kind=="qimen"),
              snap.cells.count==(ziwei ? 12:9),Set(snap.cells.map(\.id)).count==snap.cells.count,
              snap.cells.allSatisfy({!$0.title.isEmpty && !$0.lines.isEmpty}),
              let art=UIImage(named:ziwei ? "XL22ZiweiArt":"XL22QimenArt"),art.size.width>0,art.size.height>0 else{throw Failure.invalid}
        let ink=ziwei ? UIColor(red:0.25,green:0.15,blue:0.36,alpha:1):UIColor(red:0.34,green:0.21,blue:0.12,alpha:1)
        let paper=ziwei ? UIColor(red:0.96,green:0.93,blue:0.98,alpha:1):UIColor(red:0.98,green:0.94,blue:0.87,alpha:1)
        let gold=UIColor(red:0.66,green:0.48,blue:0.24,alpha:1)
        let encoder=JSONEncoder();encoder.outputFormatting=[.sortedKeys]
        let fingerprint=hash(try encoder.encode(snap))
        let imageRect=CGRect(x:444,y:48,width:108,height:126)
        let title=try measured([snap.title],in:CGRect(x:48,y:48,width:380,height:54),size:28,minimum:23,bold:true,color:ink)
        let summary=try measured(snap.summary,in:CGRect(x:48,y:101,width:380,height:139),size:13,minimum:10.5,color:ink)
        let headerEnd=max(imageRect.maxY,summary.last?.rect.maxY ?? 101)
        let columns=3,gridY=headerEnd+13,gridBottom:CGFloat=790,gap:CGFloat=7
        let rows=ziwei ? 4:3
        let w=(504-2*gap)/3
        let h=(gridBottom-gridY-CGFloat(rows-1)*gap)/CGFloat(rows)
        var rects=[CGRect](),blocks=[[Block]]()
        for (i,cell) in snap.cells.enumerated(){
            let r=CGRect(x:48+CGFloat(i%columns)*(w+gap),y:gridY+CGFloat(i/columns)*(h+gap),width:w,height:h)
            rects.append(r)
            let a=try measured([cell.title],in:CGRect(x:r.minX+8,y:r.minY+6,width:r.width-16,height:33),size:15,minimum:11,bold:true,color:gold)
            let b=try measured(cell.lines,in:CGRect(x:r.minX+8,y:r.minY+40,width:r.width-16,height:r.height-46),size:ziwei ? 12:17,minimum:9.5,color:ink)
            blocks.append(a+b)
        }
        let foot=try measured(["人物 UUID："+snap.owner.uuidString,"资料指纹："+String(fingerprint.prefix(16)),
            "传统文化研习 · 仅导出实际排盘资料，不作现实预测。"],in:CGRect(x:48,y:802,width:504,height:68),size:12,minimum:10,color:ink)
        let fmt=UIGraphicsImageRendererFormat();fmt.scale=3;fmt.opaque=true
        let data=UIGraphicsImageRenderer(size:CGSize(width:600,height:900),format:fmt).pngData{context in
            let cg=context.cgContext
            paper.setFill();cg.fill(CGRect(x:0,y:0,width:600,height:900))
            gold.setStroke();let border=UIBezierPath(roundedRect:CGRect(x:24,y:24,width:552,height:852),cornerRadius:10);border.lineWidth=1.4;border.stroke()
            let pictureFrame=UIBezierPath(roundedRect:imageRect,cornerRadius:7)
            gold.withAlphaComponent(0.18).setFill();pictureFrame.fill()
            cg.saveGState()
            let inset=imageRect.insetBy(dx:3,dy:3)
            UIBezierPath(roundedRect:inset,cornerRadius:5).addClip()
            let scale=max(inset.width/art.size.width,inset.height/art.size.height)
            let s=CGSize(width:art.size.width*scale,height:art.size.height*scale)
            art.draw(in:CGRect(x:inset.midX-s.width/2,y:inset.midY-s.height/2,width:s.width,height:s.height))
            cg.restoreGState()
            gold.setStroke();pictureFrame.lineWidth=1;pictureFrame.stroke()
            cg.setStrokeColor(gold.cgColor);cg.setLineWidth(0.7)
            cg.move(to:CGPoint(x:48,y:gridY-6));cg.addLine(to:CGPoint(x:552,y:gridY-6));cg.strokePath()
            title.forEach{$0.draw()};summary.forEach{$0.draw()}
            for (i,r) in rects.enumerated(){
                let panel=UIBezierPath(roundedRect:r,cornerRadius:7)
                UIColor.white.withAlphaComponent(0.65).setFill();panel.fill()
                gold.withAlphaComponent(0.72).setStroke();panel.lineWidth=0.7;panel.stroke()
                blocks[i].forEach{$0.draw()}
            }
            gold.setStroke();cg.setLineWidth(0.7);cg.move(to:CGPoint(x:48,y:797));cg.addLine(to:CGPoint(x:552,y:797));cg.strokePath()
            foot.forEach{$0.draw()}
        }
        guard let image=UIImage(data:data)?.cgImage,image.width==1800,image.height==2700 else{throw Failure.invalid}
        let dir=root.appendingPathComponent(expectedOwner.uuidString,isDirectory:true).appendingPathComponent(UUID().uuidString,isDirectory:true)
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        var complete=false;defer{if !complete{try? FileManager.default.removeItem(at:dir)}}
        let url=dir.appendingPathComponent(snap.kind+"-poster.png"),manifest=dir.appendingPathComponent("manifest.json")
        try data.write(to:url,options:[.atomic,.completeFileProtection])
        let receipt=Receipt(snapshot:snap,snapshotSHA256:fingerprint,pngSHA256:hash(data),pixels:[1800,2700],visualApproved:false)
        try encoder.encode(receipt).write(to:manifest,options:[.atomic,.completeFileProtection])
        guard hash(try Data(contentsOf:url))==receipt.pngSHA256 else{throw Failure.invalid}
        complete=true
        return Files(owner:snap.owner,png:url,manifest:manifest)
    }
}
