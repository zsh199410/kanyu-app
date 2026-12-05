import Foundation
import UIKit
import CryptoKit
import PDFKit

// Publication candidate: data only, no unverified fortune or health claims.
// The only textual citations are the existing seed; no imported or quarantined corpus.
enum XL31PublicationError:Error,LocalizedError {
    case ownerMismatch,invalidInput,layout,missingFont,invalidPDF,invalidPoster
    var errorDescription:String?{
        switch self {
        case .ownerMismatch:return "人物归属不一致，已阻止导出。"
        case .invalidInput:return "排盘输入或引擎字段不完整，已阻止导出。"
        case .layout:return "正文超过固定分页容量，已阻止导出，不截断内容。"
        case .missingFont:return "缺少已注册的出版字体，已阻止导出。"
        case .invalidPDF:return "PDF页数、页码、内容或归属未通过校验。"
        case .invalidPoster:return "海报尺寸或编码未通过校验。"
        }
    }
}
struct XL31PublicationPage:Codable,Equatable {
    let number:Int
    let title:String
    let lines:[String]
}
struct XL31PublicationSnapshot {
    let owner:UUID
    let name:String
    let pages:[XL31PublicationPage]
    let pillars:[String]
    let elements:[String]
    let sourceIDs:[String]
    let fingerprint:String
    private static let heads=["年柱","月柱","日柱","时柱"]
    private static let wx=["木","火","土","金","水"]
    private static func clock(_ date:Date)->String {
        let f=DateFormatter()
        f.calendar=Calendar(identifier:.gregorian);f.locale=Locale(identifier:"en_US_POSIX")
        f.timeZone=TimeZone(secondsFromGMT:28800);f.dateFormat="yyyy-MM-dd HH:mm:ss"
        return f.string(from:date)+" UTC+8"
    }
    static func sha(_ bytes:Data)->String{SHA256.hash(data:bytes).map{String(format:"%02x",$0)}.joined()}
    // No public initializer accepting disconnected chart data. Bind the same owner's input
    // once, then derive the report and poster from one immutable engine snapshot.
    init(profile:XLProfile,birth:XL22Birth,asOf:Date=Date())throws{
        guard profile.id==birth.owner else{throw XL31PublicationError.ownerMismatch}
        let clean=profile.name.trimmingCharacters(in:.whitespacesAndNewlines)
        guard birth.valid, !clean.isEmpty,clean.count<=80,asOf.timeIntervalSince1970.isFinite,
              clean.rangeOfCharacter(from:.controlCharacters)==nil else{throw XL31PublicationError.invalidInput}
        let bz=BaziEngine.paipan(clock:birth.clock,gender:birth.gender,longitude:birth.longitude)
        let zw=ZiweiEngine.chart(clock:birth.clock,gender:birth.gender,longitude:birth.longitude)
        guard bz.pillars.count==4,bz.pillars.allSatisfy({$0.count==2}),
              bz.stemShiShen.count==4,bz.hideGan.count==4,bz.hideShiShen.count==4,bz.diShi.count==4,bz.naYin.count==4,
              bz.wuxingPercents.count==5,bz.wuxingPercents.allSatisfy({$0.isFinite && (0...100).contains($0)}),
              zw.palaces.count==12,zw.palaces.indices.contains(zw.mingGong),zw.palaces.indices.contains(zw.shenGong),
              zw.palaces.allSatisfy({ZiweiCore.DZ.indices.contains($0.branch)}),
              !bz.dayunGanZhi.isEmpty,bz.qiyunYear>0 else{throw XL31PublicationError.invalidInput}
        owner=profile.id;name=clean;pillars=bz.pillars
        elements=zip(Self.wx,bz.wuxingPercents).map{label,value in label+" "+String(format:"%.1f%%",value)}
        let seed=XLClassicsSeed.entries
        guard seed.count==3,Set(seed.map(\.id)).count==3 else{throw XL31PublicationError.invalidInput}
        var citations=[String]()
        for s in seed {
            guard let url=XLClassicsSeed.sourceURL(id:s.id),!s.excerpt.isEmpty else{throw XL31PublicationError.invalidInput}
            citations += [s.title+" ["+s.id+"]","原文："+s.excerpt,"出处："+url.absoluteString]
        }
        sourceIDs=seed.map(\.id)
        var cal=Calendar(identifier:.gregorian);cal.timeZone=TimeZone(secondsFromGMT:28800)!
        let year=cal.component(.year,from:asOf)
        guard (1901...2098).contains(year) else{throw XL31PublicationError.invalidInput}
        var annual=["参照年份："+String(year)]
        if let index=bz.dayunGanZhi.indices.first(where:{year>=bz.dayunStartYear($0) && year<=bz.dayunStartYear($0)+9}){
            let start=bz.dayunStartYear(index)
            annual.append("当前大运："+bz.dayunGanZhi[index])
            annual += (start...(start+9)).map{"\($0) 年  "+BaziChart.yearGanZhi($0)}
        }else{
            annual.append("参照年份不在已排大运范围；不指定当前大运。")
            annual += (year...(year+9)).map{"\($0) 年  "+BaziChart.yearGanZhi($0)}
        }
        func stars(_ s:[(star:String,mutagen:String?)])->String{
            s.isEmpty ? "无" : s.map{$0.star+($0.mutagen.map{"（化"+$0+"）"} ?? "")}.joined(separator:"、")
        }
        func palaceRows(_ slice:ArraySlice<ZiweiPalace>)->[String]{
            slice.flatMap{p in
                [p.name+" · "+p.stem+String(ZiweiCore.DZ[p.branch])+(p.isBody ? " · 身宫":""),
                 "主星："+stars(p.majors),"辅星："+stars(p.minors)+"  大限："+p.decadal.map(String.init).joined(separator:"–")]
            }
        }
        let four=Self.heads.indices.map{i in
            Self.heads[i]+"  "+bz.pillars[i]+"  干十神："+bz.stemShiShen[i]+"  星运："+bz.diShi[i]+"  纳音："+bz.naYin[i]
        }
        let hidden=Self.heads.indices.map{i in
            Self.heads[i]+"  藏干："+bz.hideGan[i].joined(separator:"、")+"  十神："+bz.hideShiShen[i].joined(separator:"、")
        }
        let decade=bz.dayunGanZhi.indices.map{i in
            "\(bz.dayunStartYear(i))–\(bz.dayunStartYear(i)+9)  "+bz.dayunGanZhi[i]+"运"
        }
        let parts:[(String,[String])]=[
            ("命书 · 专业排盘资料",["命主："+clean,"人物 UUID："+profile.id.uuidString,"四柱："+bz.pillars.joined(separator:" · "),"五行局："+zw.juName,"仅供传统文化研习；不作现实预测、医学诊断或决策依据。"]),
            ("目录",[]),
            ("生辰与排盘口径",["生辰："+Self.clock(birth.clock),"性别输入："+(birth.gender=="M" ? "男":"女"),"经度："+(birth.longitude.map{String(format:"%.4f",$0)} ?? "未启用经度校正"),"真太阳时："+(bz.trueSolarDate.map(Self.clock) ?? "未启用"),"农历："+bz.lunarText,"上一节气："+bz.prevJieQiText,"下一节气："+bz.nextJieQiText,bz.nextJieQiGapText,"八字晚子时设置 sect="+String(AppSettings.baziSect),"紫微闰月归下月："+(AppSettings.ziweiLeapNext ? "是":"否"),"紫微晚子时归次日："+(AppSettings.ziweiLateZiNext ? "是":"否")]),
            ("四柱细盘",four+["日主："+bz.rizhu,"日柱旬空："+bz.xunKong]),
            ("藏干与十神",hidden+["藏干及十神直接取自引擎，非性格判断。"]),
            ("五行结构",elements+["权重口径：天干各1，藏干本气1／中气0.5／余气0.3；归一化。","该占比是规则数据，不是人体健康或命运评分。"]),
            ("胎元、胎息及命身宫",["胎元："+bz.taiYuan,"胎息："+bz.taiXi,"命宫："+bz.mingGong,"身宫："+bz.shenGong,"起运方向："+bz.qiyunDirection,"起运日期："+bz.qiyunDate]),
            ("大运序列",decade),
            ("流年干支序列",annual+["只列引擎干支，不生成未经核验的逐年断语。"]),
            ("紫微十二宫 · 上",["五行局："+zw.juName,"命宫："+zw.palaces[zw.mingGong].name+" · "+String(ZiweiCore.DZ[zw.mingGong]),"身宫："+zw.palaces[zw.shenGong].name+" · "+String(ZiweiCore.DZ[zw.shenGong])]+palaceRows(zw.palaces.prefix(6))),
            ("紫微十二宫 · 下",palaceRows(zw.palaces.suffix(6))),
            ("原典引用与边界",citations+["仅为术语文化背景，不推导个人吉凶。","新增古籍候选569条未获生产审批，本报告不引用。","解读维度与合参断语尚待来源核验，本候选不生成。"])
        ]
        var p=parts.enumerated().map{XL31PublicationPage(number:$0.offset+1,title:$0.element.0,lines:$0.element.1.filter{!$0.isEmpty})}
        p[1]=XL31PublicationPage(number:2,title:"目录",lines:p.filter{$0.number != 2}.map{"\($0.number)  "+$0.title})
        pages=p
        let encoder=JSONEncoder();encoder.outputFormatting=[.sortedKeys]
        fingerprint=Self.sha(try encoder.encode(p))
    }
}
struct XL31PublicationManifest:Codable {
    let ownerUUID:String
    let reportID:String
    let snapshotSHA256:String
    let pdfSHA256:String
    let posterSHA256:String
    let pageCount:Int
    let pages:[XL31PublicationPage]
    let posterPixels:[Int]
    let sourceIDs:[String]
    let visualApproved:Bool
}
struct XL31PublicationFiles {
    let pdf:URL;let poster:URL;let manifest:URL
    let owner:UUID
}
@MainActor enum XL31Publication {
    static let a4=CGRect(x:0,y:0,width:595,height:842)
    static let posterSize=CGSize(width:600,height:900)
    private static let ink=UIColor(red:0.12,green:0.22,blue:0.20,alpha:1)
    private static let paper=UIColor(red:0.97,green:0.95,blue:0.89,alpha:1)
    private static let gold=UIColor(red:0.59,green:0.43,blue:0.19,alpha:1)
    private static func font(_ size:CGFloat,bold:Bool=false)throws->UIFont{
        guard let f=UIFont(name:bold ? "NotoSerifCJKsc-SemiBold":"NotoSerifCJKsc-Regular",size:size) else{throw XL31PublicationError.missingFont}
        return f
    }
    // PDFKit extracted the bundled Noto font's shared glyphs as radical codepoints
    // (e.g. U+2EDA instead of U+9875) and alternate punctuation. Try the
    // system CJK font for PDF text only; preserve exact full-text verification.
    private static func pdfFont(_ size:CGFloat,bold:Bool=false)throws->UIFont{
        guard let f=UIFont(name:bold ? "PingFangSC-Semibold":"PingFangSC-Regular",size:size) else{throw XL31PublicationError.missingFont}
        return f
    }
    private static func attrs(_ f:UIFont,color:UIColor=ink)->[NSAttributedString.Key:Any]{
        let style=NSMutableParagraphStyle()
        style.lineSpacing=3;style.lineBreakMode = .byCharWrapping
        return [.font:f,.foregroundColor:color,.paragraphStyle:style,.ligature:0]
    }
    private struct Placed{let text:String;let rect:CGRect;let attributes:[NSAttributedString.Key:Any]}
    // One layout plan is used for both fit checking and drawing. No clipping,
    // shrinking-to-zero or silent paragraph omission to force the twelve-page contract.
    private static func layout(_ lines:[String],font:UIFont,x:CGFloat,y:CGFloat,width:CGFloat,bottom:CGFloat,gap:CGFloat)throws->[Placed]{
        let a=attrs(font);var cursor=y;var output=[Placed]()
        for line in lines{
            let height=ceil((line as NSString).boundingRect(with:CGSize(width:width,height:.greatestFiniteMagnitude),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:a,context:nil).height)+2
            guard height.isFinite,height>0,cursor+height<=bottom else{throw XL31PublicationError.layout}
            output.append(Placed(text:line,rect:CGRect(x:x,y:cursor,width:width,height:height),attributes:a));cursor+=height+gap
        }
        return output
    }
    private static func draw(_ p:Placed){
        (p.text as NSString).draw(with:p.rect,options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:p.attributes,context:nil)
    }
    private static func label(_ text:String,x:CGFloat,y:CGFloat,width:CGFloat,height:CGFloat,font:UIFont,color:UIColor=ink){
        (text as NSString).draw(with:CGRect(x:x,y:y,width:width,height:height),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:attrs(font,color:color),context:nil)
    }
    private static func frame(_ ctx:CGContext,size:CGSize){
        ctx.setFillColor(paper.cgColor);ctx.fill(CGRect(origin:.zero,size:size))
        ctx.setStrokeColor(gold.cgColor);ctx.setLineWidth(1.25)
        ctx.stroke(CGRect(x:22,y:22,width:size.width-44,height:size.height-44))
        ctx.setStrokeColor(ink.withAlphaComponent(0.3).cgColor);ctx.setLineWidth(0.5)
        ctx.stroke(CGRect(x:28,y:28,width:size.width-56,height:size.height-56))
    }
    private static func pdf(_ snap:XL31PublicationSnapshot,to url:URL)throws{
        guard snap.pages.map(\.number)==Array(1...12) else{throw XL31PublicationError.invalidPDF}
        let body=try pdfFont(12),small=try pdfFont(9),heading=try pdfFont(26,bold:true),cover=try pdfFont(36,bold:true)
        var plan=[[Placed]]()
        for p in snap.pages{
            plan.append(try layout(p.lines,font:p.number==1 ? try pdfFont(15):body,x:52,y:p.number==1 ? 300:130,width:491,bottom:744,gap:p.number==1 ? 15:5))
        }
        let meta:[String:Any]=[
            kCGPDFContextTitle as String:"玄理阁 · "+snap.name+" · 专业命书",
            kCGPDFContextAuthor as String:"玄理阁",
            kCGPDFContextSubject as String:"传统文化排盘资料候选",
            kCGPDFContextKeywords as String:"personID="+snap.owner.uuidString+";snapshotSHA256="+snap.fingerprint+";tier=professional"
        ]
        var media=a4
        guard let cg=CGContext(url as CFURL,mediaBox:&media,meta as CFDictionary) else{throw XL31PublicationError.invalidPDF}
        for (i,p) in snap.pages.enumerated(){
            cg.beginPDFPage(nil);cg.saveGState();cg.translateBy(x:0,y:a4.height);cg.scaleBy(x:1,y:-1)
            UIGraphicsPushContext(cg);frame(cg,size:a4.size)
            label("玄理阁   /   专业排盘资料",x:52,y:43,width:491,height:26,font:small,color:gold)
            label(p.title,x:52,y:i==0 ? 190:77,width:491,height:i==0 ? 95:46,font:i==0 ? cover:heading)
            for item in plan[i]{draw(item)}
            label("人物 UUID："+snap.owner.uuidString,x:52,y:765,width:491,height:20,font:small)
            label("第 \(p.number) 页 / 共 12 页  ·  "+String(snap.fingerprint.prefix(12)),x:52,y:790,width:491,height:20,font:small,color:gold)
            UIGraphicsPopContext();cg.restoreGState();cg.endPDFPage()
        }
        cg.closePDF()
    }
    static func normalized(_ text:String)->String{text.filter{!$0.isWhitespace}}
    // Diagnostic-only evidence: preserve every existing verification condition.
    // Debug logs contain only check names, counts, indexes and booleans, not personal text.
    private static func verificationTrace(_ text:String){
        #if DEBUG
        print("XL31_F_DIAG "+text)
        #endif
    }
    static func verifyPDF(_ data:Data,snapshot:XL31PublicationSnapshot,diagnosticFixture:Bool=false)throws{
        guard let doc=PDFDocument(data:data) else{
            verificationTrace("document_open=false")
            throw XL31PublicationError.invalidPDF
        }
        let countOK=doc.pageCount==12
        verificationTrace("document_open=true pages=\(doc.pageCount) expected=12 count_ok=\(countOK)")
        let value=doc.documentAttributes?[PDFDocumentAttribute.keywordsAttribute]
        let keywords=String(describing:value ?? "")
        let ownerOK=keywords.contains("personID="+snapshot.owner.uuidString)
        let fingerprintOK=keywords.contains(snapshot.fingerprint)
        verificationTrace("keywords_type=\(value.map{String(describing:type(of:$0))} ?? "missing") owner_ok=\(ownerOK) fingerprint_ok=\(fingerprintOK)")
        var allOK=countOK && ownerOK && fingerprintOK
        for p in snapshot.pages{
            guard let page=doc.page(at:p.number-1) else{
                verificationTrace("page=\(p.number) missing=true");allOK=false;continue
            }
            let mediaOK=page.bounds(for:.mediaBox)==a4
            guard let raw=page.string else{
                verificationTrace("page=\(p.number) media_ok=\(mediaOK) text_available=false");allOK=false;continue
            }
            let s=normalized(raw)
            let titleOK=s.contains(normalized(p.title))
            let numberOK=s.contains(normalized("第 \(p.number) 页 / 共 12 页"))
            let pageOwnerOK=s.contains(snapshot.owner.uuidString)
            let missing=p.lines.indices.filter{!s.contains(normalized(p.lines[$0]))}
            let contentOK=missing.isEmpty
            verificationTrace("page=\(p.number) media_ok=\(mediaOK) text_available=true extracted_count=\(s.count) title_ok=\(titleOK) number_ok=\(numberOK) owner_ok=\(pageOwnerOK) content_ok=\(contentOK) missing_line_indexes=\(missing.map(String.init).joined(separator:","))")
            #if DEBUG
            // Explicitly opted-in by synthetic XCTest fixtures only. Production calls use false.
            if diagnosticFixture && (!titleOK || !numberOK || !pageOwnerOK || !contentOK) {
                func scalars(_ value:String)->String {
                    value.unicodeScalars.map{String($0.value,radix:16,uppercase:true)}.joined(separator:" ")
                }
                verificationTrace("fixture_page=\(p.number) actual_scalars=\(scalars(raw))")
                verificationTrace("fixture_page=\(p.number) expected_title_scalars=\(scalars(p.title)) expected_number_scalars=\(scalars("第 \(p.number) 页 / 共 12 页"))")
                for i in missing {
                    verificationTrace("fixture_page=\(p.number) expected_line=\(i) scalars=\(scalars(p.lines[i]))")
                }
            }
            #endif
            allOK=allOK && mediaOK && titleOK && numberOK && pageOwnerOK && contentOK
        }
        verificationTrace("verification_pass=\(allOK)")
        guard allOK else{throw XL31PublicationError.invalidPDF}
    }
    private static func poster(_ snap:XL31PublicationSnapshot)throws->Data{
        let title=try font(36,bold:true),body=try font(18),small=try font(12),pillar=try font(35,bold:true)
        let header=try layout(["命主："+snap.name,"人物 UUID："+snap.owner.uuidString],font:small,x:48,y:150,width:504,bottom:248,gap:8)
        let foot=try layout(["规则数据 · 非命运或健康评分","传统文化研习参考，不作为现实决策依据。","资料指纹："+String(snap.fingerprint.prefix(16))],font:small,x:48,y:740,width:504,bottom:860,gap:7)
        let format=UIGraphicsImageRendererFormat();format.scale=3;format.opaque=true
        let data=UIGraphicsImageRenderer(size:posterSize,format:format).pngData{context in
            let cg=context.cgContext;frame(cg,size:posterSize)
            label("玄理阁  /  八字排盘",x:48,y:58,width:504,height:70,font:title)
            header.forEach(draw)
            for (i,s) in snap.pillars.enumerated(){
                let x=CGFloat(48+i*126)
                cg.setStrokeColor(gold.cgColor);cg.stroke(CGRect(x:x,y:270,width:118,height:150))
                label(["年柱","月柱","日柱","时柱"][i],x:x+13,y:286,width:100,height:38,font:body)
                label(s,x:x+12,y:334,width:100,height:72,font:pillar)
            }
            label("五行结构",x:48,y:470,width:504,height:40,font:body,color:gold)
            for (i,s) in snap.elements.enumerated(){
                label(s,x:58,y:520+CGFloat(i)*37,width:484,height:35,font:body)
            }
            foot.forEach(draw)
        }
        guard let image=UIImage(data:data)?.cgImage,image.width==1800,image.height==2700 else{throw XL31PublicationError.invalidPoster}
        return data
    }
    static func export(_ snap:XL31PublicationSnapshot,expectedOwner:UUID,root:URL,diagnosticFixture:Bool=false)throws->XL31PublicationFiles{
        guard expectedOwner==snap.owner else{throw XL31PublicationError.ownerMismatch}
        let id=UUID().uuidString
        let dir=root.appendingPathComponent(expectedOwner.uuidString,isDirectory:true).appendingPathComponent(id,isDirectory:true)
        let fm=FileManager.default;try fm.createDirectory(at:dir,withIntermediateDirectories:true)
        var complete=false;defer{if !complete{try? fm.removeItem(at:dir)}}
        let pdfURL=dir.appendingPathComponent("professional.pdf"),posterURL=dir.appendingPathComponent("poster-3x.png"),manifestURL=dir.appendingPathComponent("manifest.json")
        try pdf(snap,to:pdfURL)
        let bytes=try Data(contentsOf:pdfURL)
        try verifyPDF(bytes,snapshot:snap,diagnosticFixture:diagnosticFixture)
        let png=try poster(snap);try png.write(to:posterURL,options:.atomic)
        let m=XL31PublicationManifest(ownerUUID:snap.owner.uuidString,reportID:id,snapshotSHA256:snap.fingerprint,pdfSHA256:XL31PublicationSnapshot.sha(bytes),posterSHA256:XL31PublicationSnapshot.sha(png),pageCount:12,pages:snap.pages,posterPixels:[1800,2700],sourceIDs:snap.sourceIDs,visualApproved:false)
        let encoder=JSONEncoder();encoder.outputFormatting=[.sortedKeys,.prettyPrinted]
        try encoder.encode(m).write(to:manifestURL,options:.atomic)
        complete=true
        return XL31PublicationFiles(pdf:pdfURL,poster:posterURL,manifest:manifestURL,owner:snap.owner)
    }
}
