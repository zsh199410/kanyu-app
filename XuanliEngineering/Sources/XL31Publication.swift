import Foundation
import UIKit
import CryptoKit
import PDFKit
import CoreText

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
    let elementPercents:[Double]
    let posterPillarDetails:[[String]]
    let posterSummary:[String]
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
        elementPercents=bz.wuxingPercents.map{Double($0)}
        posterPillarDetails=Self.heads.indices.map{i in
            ["十神："+bz.stemShiShen[i],"星运："+bz.diShi[i],"纳音："+bz.naYin[i],"藏干："+bz.hideGan[i].joined(separator:"、")]
        }
        posterSummary=["日主："+bz.rizhu+"    旬空："+bz.xunKong,
                       "胎元："+bz.taiYuan+"    胎息："+bz.taiXi+"    命宫："+bz.mingGong,
                       "起运："+bz.qiyunDirection+"    "+bz.qiyunDate]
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
            ("大运序列",decade+XL22PublicationReading.lines(bz)),
            ("流年干支序列",annual+["只列引擎干支，不生成未经核验的逐年断语。"]),
            ("紫微十二宫 · 上",["五行局："+zw.juName,"命宫："+zw.palaces[zw.mingGong].name+" · "+String(ZiweiCore.DZ[zw.mingGong]),"身宫："+zw.palaces[zw.shenGong].name+" · "+String(ZiweiCore.DZ[zw.shenGong])]+palaceRows(zw.palaces.prefix(6))),
            ("紫微十二宫 · 下",palaceRows(zw.palaces.suffix(6))),
            ("原典引用与边界",citations+["仅为术语文化背景，不推导个人吉凶。","新增古籍候选569条未获生产审批，本报告不引用。","解读维度与合参断语尚待来源核验，本候选不生成。"])
        ]
        var p=parts.enumerated().map{XL31PublicationPage(number:$0.offset+1,title:$0.element.0,lines:$0.element.1.filter{!$0.isEmpty})}
        // Same immutable chart pair and UUID; consume only the structured 32B
        // computation, not the old prediction prose or a separate chart.
        let cross=try XL32CrossCalculation.features(owner:profile.id,bz:bz,zw:zw,referenceYear:year)
        guard cross.owner==owner,cross.pillars==pillars,cross.referenceYear==year else{throw XL31PublicationError.ownerMismatch}
        let sections=try Self.supplementLines(cross)
        for (number,lines) in sections {
            let original=p[number-1]
            p[number-1]=XL31PublicationPage(number:original.number,title:original.title,lines:original.lines+lines)
        }
        let toc=p.filter{$0.number != 2}.flatMap{page -> [String] in
            let original="\(page.number)  "+page.title
            guard let section=sections[page.number]?.first else{return [original]}
            return [original,"\(page.number)  "+section]
        }
        p[1]=XL31PublicationPage(number:2,title:"目录",lines:toc)
        pages=p
        let encoder=JSONEncoder();encoder.outputFormatting=[.sortedKeys]
        fingerprint=Self.sha(try encoder.encode(p))
    }
    // Only values from the independently compared 32B receipt. No inferred
    // career, investment, relationship or disease outcomes. Missing individual
    // backtesting evidence is deliberately left blank on every section.
    private static func supplementLines(_ cross:XL32CrossReceipt)throws->[Int:[String]]{
        func count(_ key:String)throws->String{
            guard let v=cross.counts[key],v>=0 else{throw XL31PublicationError.invalidInput}
            return String(v)
        }
        func flag(_ key:String)throws->String{
            guard let v=cross.flags[key] else{throw XL31PublicationError.invalidInput}
            return v ? "是":"否"
        }
        func branch(_ key:String)throws->String{
            guard let v=cross.branches[key],!v.isEmpty else{throw XL31PublicationError.invalidInput}
            return v
        }
        func stars(_ key:String)throws->String{
            guard let v=cross.stars[key] else{throw XL31PublicationError.invalidInput}
            return v.isEmpty ? "无":v.joined(separator:"、")
        }
        let empty="个人回测：　（缺少经核验证据，留空）"
        guard Self.wx.indices.contains(cross.weakestElementIndex),
              cross.weakestElementPercent.isFinite,(0...100).contains(cross.weakestElementPercent) else{throw XL31PublicationError.invalidInput}
        return [
            4:["职业",
               "32B传统规则计数：官杀"+(try count("guan"))+"、印"+(try count("yin"))+"、食伤"+(try count("shi"))+"、财"+(try count("cai"))+"。",
               "月令本气十神："+(try branch("monthSS"))+"；禄刃规则命中："+(try flag("jianLu"))+"。",
               "官禄宫主星："+(try stars("guan"))+"。",
               empty,"仅列传统术语及计算数据，不推断职业方向、收入或升迁。"],
            5:["财运",
               "32B传统规则计数：财星"+(try count("cai"))+"；财库支"+(try branch("ku"))+"、出现"+(try count("ku"))+"处。",
               "财星本气根规则命中："+(try flag("caiRoot"))+"。",
               "财帛宫化禄："+(try stars("luCai"))+"；田宅宫化禄："+(try stars("luTian"))+"；财帛宫化忌："+(try stars("jiCai"))+"。",
               empty,"不推断收益、损失或应期，不作为投资、借贷或置产依据。"],
            6:["婚姻",
               "32B传统规则计数：配偶星"+(try count("spouse"))+"；本气根规则命中："+(try flag("spouseRoot"))+"。",
               "日支："+(try branch("day"))+"；最强日支关系权重："+(try count("relationWeight"))+"。",
               "夫妻宫主星："+(try stars("fu"))+"；化忌："+(try stars("jiFu"))+"。",
               empty,"仅列规则标签，不推断婚期、伴侣特征或关系结果。"],
            7:["健康",
               "32B传统五行结构最小占比："+Self.wx[cross.weakestElementIndex]+" "+String(format:"%.1f%%",locale:Locale(identifier:"en_US_POSIX"),cross.weakestElementPercent)+"。",
               "该数值是排盘权重，不是生理指标、体质测量或疾病风险评分。",
               empty,"不以命理推断疾病、器官功能或治疗方案。",
               "如有症状或健康疑问，请咨询正规医疗机构；出现紧急症状应及时就医。"]
        ]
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
        // Use visible vector glyphs with explicit Unicode mapping at generation time.
        // No invisible duplicate text, post-extraction substitution, or weakened checks.
        let writer=try XL31MappedPDF(regular:font(12),bold:font(26,bold:true))
        for p in snap.pages{
            try writer.beginPage()
            writer.publicationOrnament(cover:p.number==1)
            try writer.label("玄理阁   /   专业排盘资料",x:52,y:43,width:491,height:26,size:9,bold:false,gold:true)
            try writer.label(p.title,x:52,y:p.number==1 ? 184:77,width:491,height:p.number==1 ? 80:46,size:p.number==1 ? 36:26,bold:true)
            var y:CGFloat=p.number==1 ? 266:130
            let size:CGFloat=p.number==1 ? 15:12
            for line in p.lines {
                let sectionHeading=[4:"职业",5:"财运",6:"婚姻",7:"健康"][p.number]==line
                if sectionHeading{y += 10}
                let h=try writer.label(line,x:52,y:y,width:491,height:744-y,size:sectionHeading ? 16:size,bold:sectionHeading,gold:sectionHeading)
                y += h+(p.number==1 ? 15:5)
            }
            try writer.label("人物 UUID："+snap.owner.uuidString,x:52,y:765,width:491,height:20,size:9,bold:false)
            // Exact page-number footer; full fingerprint remains in metadata and manifest.
            try writer.label("第 \(p.number) 页 / 共 12 页",x:52,y:790,width:491,height:20,size:9,bold:false,gold:true)
            writer.endPage()
        }
        try writer.finish(snapshot:snap).write(to:url,options:.atomic)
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
            // Reject radical codepoints in the actual extracted PDF, not a normalized proxy.
            let radicalCount=raw.unicodeScalars.filter{(0x2E80...0x2EFF).contains($0.value) || (0x2F00...0x2FD5).contains($0.value)}.count
            verificationTrace("page=\(p.number) raw_radical_count=\(radicalCount)")
            allOK=allOK && radicalCount==0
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
    // Use the already reviewed mountain artwork; no generated chart data or
    // unapproved red-sun candidate is substituted for it.
    static let posterArtworkName="XL22HomeCoreMountains"
    private static func poster(_ snap:XL31PublicationSnapshot)throws->Data{
        let title=try font(30,bold:true),body=try font(18,bold:true),small=try font(12)
        let detail=try font(11),pillar=try font(35,bold:true),caption=try font(14)
        guard snap.pillars.count==4,snap.posterPillarDetails.count==4,
              snap.elementPercents.count==5,snap.elements.count==5,
              snap.elementPercents.allSatisfy({$0.isFinite && (0...100).contains($0)}),
              let artwork=UIImage(named:posterArtworkName),artwork.size.width>0,artwork.size.height>0
        else{throw XL31PublicationError.invalidPoster}
        let header=try layout(["命主："+snap.name,"人物 UUID："+snap.owner.uuidString],
                              font:small,x:48,y:124,width:504,bottom:207,gap:5)
        let details=try snap.posterPillarDetails.enumerated().map{i,lines in
            try layout(lines,font:detail,x:CGFloat(48+i*128)+8,y:330,width:104,bottom:421,gap:2)
        }
        let summary=try layout(snap.posterSummary,font:small,x:62,y:700,width:476,bottom:775,gap:3)
        let foot=try layout(["规则数据 · 非命运或健康评分","传统文化研习参考，不作为现实决策依据。",
                             "资料指纹："+String(snap.fingerprint.prefix(16))],
                            font:small,x:48,y:789,width:504,bottom:866,gap:3)
        let colors:[UIColor]=[
            UIColor(red:0.28,green:0.49,blue:0.38,alpha:1),
            UIColor(red:0.65,green:0.23,blue:0.20,alpha:1),
            UIColor(red:0.61,green:0.45,blue:0.24,alpha:1),
            UIColor(red:0.53,green:0.53,blue:0.49,alpha:1),
            UIColor(red:0.24,green:0.40,blue:0.52,alpha:1)]
        let format=UIGraphicsImageRendererFormat();format.scale=3;format.opaque=true
        let data=UIGraphicsImageRenderer(size:posterSize,format:format).pngData{context in
            let cg=context.cgContext;frame(cg,size:posterSize)
            func panel(_ rect:CGRect,emphasis:Bool=false){
                let p=UIBezierPath(roundedRect:rect,cornerRadius:9)
                (emphasis ? UIColor(red:0.92,green:0.94,blue:0.88,alpha:1) : UIColor.white.withAlphaComponent(0.40)).setFill()
                p.fill();gold.withAlphaComponent(0.70).setStroke();p.lineWidth=0.8;p.stroke()
            }
            func rule(_ y:CGFloat){
                cg.setStrokeColor(gold.withAlphaComponent(0.75).cgColor);cg.setLineWidth(0.8)
                cg.move(to:CGPoint(x:48,y:y));cg.addLine(to:CGPoint(x:552,y:y));cg.strokePath()
            }
            let artRect=CGRect(x:388,y:46,width:164,height:70)
            panel(artRect)
            cg.saveGState()
            UIBezierPath(roundedRect:artRect.insetBy(dx:2,dy:2),cornerRadius:7).addClip()
            let scale=min((artRect.width-4)/artwork.size.width,(artRect.height-4)/artwork.size.height)
            let artSize=CGSize(width:artwork.size.width*scale,height:artwork.size.height*scale)
            artwork.draw(in:CGRect(x:artRect.midX-artSize.width/2,y:artRect.midY-artSize.height/2,width:artSize.width,height:artSize.height))
            cg.restoreGState()
            label("玄理阁 · 八字排盘",x:48,y:53,width:332,height:53,font:title)
            label("四柱命盘 / 传统文化资料",x:48,y:103,width:330,height:22,font:small,color:gold)
            header.forEach(draw)
            rule(211)
            label("四柱细盘",x:48,y:219,width:504,height:30,font:body,color:gold)
            for (i,s) in snap.pillars.enumerated(){
                let x=CGFloat(48+i*128)
                panel(CGRect(x:x,y:253,width:120,height:172),emphasis:i==2)
                label(["年柱","月柱","日柱","时柱"][i],x:x+10,y:258,width:100,height:23,font:small,color:gold)
                label(s,x:x+8,y:278,width:104,height:49,font:pillar)
                details[i].forEach(draw)
            }
            label("五行结构",x:48,y:440,width:200,height:31,font:body,color:gold)
            label("引擎归一化权重 · 0–100%",x:260,y:444,width:292,height:24,font:small)
            panel(CGRect(x:48,y:474,width:504,height:185))
            for i in snap.elements.indices{
                let y=CGFloat(484+i*33)
                label(snap.elements[i],x:60,y:y,width:120,height:26,font:caption)
                let track=CGRect(x:190,y:y+7,width:344,height:12)
                UIColor(red:0.86,green:0.85,blue:0.80,alpha:1).setFill()
                UIBezierPath(roundedRect:track,cornerRadius:6).fill()
                let w=track.width*CGFloat(snap.elementPercents[i]/100)
                if w>0{
                    colors[i].setFill()
                    UIBezierPath(roundedRect:CGRect(x:track.minX,y:track.minY,width:w,height:track.height),cornerRadius:min(6,w/2)).fill()
                }
            }
            panel(CGRect(x:48,y:667,width:504,height:112))
            label("排盘要点",x:62,y:671,width:476,height:25,font:body,color:gold)
            summary.forEach(draw)
            rule(784)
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


// Self-contained PDF 1.4 writer for F only. Type3 charprocs paint real visible
// vector outlines from the bundled publication font. Each character has a
// distinct code and explicit UTF-16BE ToUnicode entry, even when glyph shapes
// coincide. The original snapshot is never normalized or rewritten.
@MainActor private final class XL31MappedPDF {
    private struct Glyph {
        let code:Int
        let unicode:String
        let advance:CGFloat
        let bounds:CGRect
        let drawing:String
    }
    private struct FontBank {
        let bold:Bool
        var glyphs:[Glyph]=[]
    }
    private struct Token {
        let bank:Int
        let code:Int
        let advance:CGFloat
    }
    private let regular:UIFont
    private let bold:UIFont
    private var banks:[FontBank]=[]
    private var lookup:[String:Token]=[:]
    private var pages:[String]=[]
    private var page:String?
    private var objects:[Data]=[]
    init(regular:UIFont,bold:UIFont)throws{
        guard let r=UIFont(name:regular.fontName,size:1000),let b=UIFont(name:bold.fontName,size:1000)
        else{throw XL31PublicationError.missingFont}
        self.regular=r;self.bold=b
    }
    private static func n(_ v:CGFloat)->String {
        String(format:"%.4f",locale:Locale(identifier:"en_US_POSIX"),Double(v))
    }
    private static func hex(_ value:String)->String {
        value.utf16.map{String(format:"%04X",Int($0))}.joined()
    }
    private static func code(_ value:Int)->String {String(format:"%02X",value)}
    private static func pathCommands(_ path:CGPath,offset:CGPoint)->String {
        var out="",current=CGPoint.zero,start=CGPoint.zero
        func xy(_ p:CGPoint)->String {n(p.x+offset.x)+" "+n(p.y+offset.y)}
        path.applyWithBlock { pointer in
            let e=pointer.pointee
            switch e.type {
            case .moveToPoint:
                current=e.points[0];start=current;out += xy(current)+" m\n"
            case .addLineToPoint:
                current=e.points[0];out += xy(current)+" l\n"
            case .addQuadCurveToPoint:
                let c=e.points[0],end=e.points[1]
                let c1=CGPoint(x:current.x+(c.x-current.x)*2/3,y:current.y+(c.y-current.y)*2/3)
                let c2=CGPoint(x:end.x+(c.x-end.x)*2/3,y:end.y+(c.y-end.y)*2/3)
                out += xy(c1)+" "+xy(c2)+" "+xy(end)+" c\n";current=end
            case .addCurveToPoint:
                out += xy(e.points[0])+" "+xy(e.points[1])+" "+xy(e.points[2])+" c\n";current=e.points[2]
            case .closeSubpath:
                out += "h\n";current=start
            @unknown default: break
            }
        }
        return out
    }
    private func token(_ character:Character,isBold:Bool)throws->Token {
        let value=String(character),key=(isBold ? "B":"R")+value
        if let found=lookup[key]{return found}
        guard !value.unicodeScalars.contains(where:{(0x2E80...0x2EFF).contains($0.value) || (0x2F00...0x2FD5).contains($0.value)})
        else{throw XL31PublicationError.invalidInput}
        let line=CTLineCreateWithAttributedString(NSAttributedString(string:value,attributes:[.font:isBold ? bold:regular,.ligature:0]))
        let advance=CGFloat(CTLineGetTypographicBounds(line,nil,nil,nil))
        guard advance.isFinite,advance>0 else{throw XL31PublicationError.layout}
        var drawing="",bounds=CGRect.null
        let runs=CTLineGetGlyphRuns(line) as NSArray
        for item in runs {
            let run=item as! CTRun
            let attrs=CTRunGetAttributes(run) as NSDictionary
            guard let attr=attrs[kCTFontAttributeName] else{throw XL31PublicationError.missingFont}
            let runFont=attr as! CTFont
            let count=CTRunGetGlyphCount(run)
            var glyphs=[CGGlyph](repeating:0,count:count),positions=[CGPoint](repeating:.zero,count:count)
            CTRunGetGlyphs(run,CFRange(location:0,length:count),&glyphs)
            CTRunGetPositions(run,CFRange(location:0,length:count),&positions)
            for i in glyphs.indices {
                guard glyphs[i] != 0 else{throw XL31PublicationError.missingFont}
                if let path=CTFontCreatePathForGlyph(runFont,glyphs[i],nil),!path.isEmpty {
                    let pos=positions[i]
                    bounds=bounds.union(path.boundingBoxOfPath.offsetBy(dx:pos.x,dy:pos.y))
                    drawing += Self.pathCommands(path,offset:pos)+"f\n"
                }
            }
        }
        guard !drawing.isEmpty || character.isWhitespace else{throw XL31PublicationError.missingFont}
        if bounds.isNull{bounds = .zero}
        let index:Int
        if let last=banks.indices.last(where:{banks[$0].bold==isBold && banks[$0].glyphs.count<200}){index=last}
        else{index=banks.count;banks.append(FontBank(bold:isBold))}
        let code=banks[index].glyphs.count+1
        let n=Self.n
        let proc="\(n(advance)) 0 \(n(bounds.minX)) \(n(bounds.minY)) \(n(bounds.maxX)) \(n(bounds.maxY)) d1\n"+drawing
        banks[index].glyphs.append(Glyph(code:code,unicode:Self.hex(value),advance:advance,bounds:bounds,drawing:proc))
        let result=Token(bank:index,code:code,advance:advance)
        lookup[key]=result;return result
    }
    func beginPage()throws {
        guard page==nil else{throw XL31PublicationError.invalidPDF}
        page="q\n0.97 0.95 0.89 rg 0 0 595 842 re f\n0.59 0.43 0.19 RG 1.25 w 22 22 551 798 re S\n0.70 0.73 0.68 RG 0.5 w 28 28 539 786 re S\nQ\n"
    }
    // Vector ornaments only; no rasterized text, additional semantic content
    // or changes to ToUnicode, glyph metrics, page count or owner checks.
    func publicationOrnament(cover:Bool){
        guard page != nil else{return}
        if cover {
            page! += """
            q
            0.92 0.94 0.88 rg 52 672 491 99 re f
            0.59 0.43 0.19 RG 0.7 w 52 672 491 99 re S
            0.69 0.24 0.20 rg
            440 728 m 440 737 447 744 456 744 c 465 744 472 737 472 728 c
            472 719 465 712 456 712 c 447 712 440 719 440 728 c f
            0.72 0.78 0.68 rg 53 672 m 53 694 l 132 740 l 200 703 l 277 752 l
            360 694 l 411 716 l 490 684 l 542 700 l 542 672 l h f
            0.34 0.49 0.40 rg 53 672 m 53 687 l 107 710 l 170 685 l 227 726 l
            308 687 l 374 709 l 429 682 l 485 695 l 542 682 l 542 672 l h f
            0.59 0.43 0.19 RG 0.6 w 64 678 m 170 678 l 227 715 l 308 678 l 530 678 l S
            Q

            """
        } else {
            page! += "q\n0.59 0.43 0.19 RG 0.6 w 52 716 m 543 716 l S\nQ\n"
        }
    }
    @discardableResult func label(_ text:String,x:CGFloat,y:CGFloat,width:CGFloat,height:CGFloat,size:CGFloat,bold:Bool,gold:Bool=false)throws->CGFloat {
        guard page != nil,width>0,height>0,size>0 else{throw XL31PublicationError.layout}
        var lines:[[Token]]=[[]],used:CGFloat=0
        for character in text {
            if character.isNewline{lines.append([]);used=0;continue}
            let t=try token(character,isBold:bold)
            let w=t.advance*size/1000
            guard w<=width else{throw XL31PublicationError.layout}
            if used+w>width && !lines[lines.count-1].isEmpty{lines.append([]);used=0}
            lines[lines.count-1].append(t);used+=w
        }
        let lineHeight=ceil(size*1.42)+3
        let total=CGFloat(lines.count)*lineHeight
        guard total<=height else{throw XL31PublicationError.layout}
        var commands=gold ? "0.59 0.43 0.19 rg\n":"0.12 0.22 0.20 rg\n"
        let n=Self.n
        for (i,line) in lines.enumerated() {
            var cursor=x,j=0
            let baseline=842-y-size*1.05-CGFloat(i)*lineHeight
            while j<line.count {
                let bank=line[j].bank
                var encoded="",advance:CGFloat=0
                while j<line.count && line[j].bank==bank {
                    encoded += Self.code(line[j].code);advance += line[j].advance*size/1000;j+=1
                }
                commands += "BT /F\(bank) \(n(size)) Tf 1 0 0 1 \(n(cursor)) \(n(baseline)) Tm <\(encoded)> Tj ET\n"
                cursor+=advance
            }
        }
        page! += commands
        return total
    }
    func endPage(){if let p=page{pages.append(p)};page=nil}
    private func reserve()->Int{objects.append(Data());return objects.count}
    private func set(_ id:Int,_ value:String){objects[id-1]=Data(value.utf8)}
    private func add(_ value:String)->Int{let id=reserve();set(id,value);return id}
    private func stream(_ value:String)->Int{
        add("<< /Length \(value.utf8.count) >>\nstream\n"+value+"\nendstream")
    }
    private func fontObject(_ bank:FontBank)->Int {
        let glyphs=bank.glyphs
        let charProcs=glyphs.map{"/g\($0.code) \(stream($0.drawing)) 0 R"}.joined(separator:" ")
        let names=glyphs.map{"/g\($0.code)"}.joined(separator:" ")
        let widths=glyphs.map{Self.n($0.advance)}.joined(separator:" ")
        var cmap="/CIDInit /ProcSet findresource begin\n12 dict begin\nbegincmap\n/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def\n/CMapName /XL31Unicode def\n/CMapType 2 def\n1 begincodespacerange\n<01> <C8>\nendcodespacerange\n"
        for i in stride(from:0,to:glyphs.count,by:100) {
            let group=glyphs[i..<min(i+100,glyphs.count)]
            cmap += "\(group.count) beginbfchar\n"
            for g in group{cmap += "<\(Self.code(g.code))> <\(g.unicode)>\n"}
            cmap += "endbfchar\n"
        }
        cmap += "endcmap\nCMapName currentdict /CMap defineresource pop\nend\nend\n"
        let mapping=stream(cmap)
        // Enclose the actual d1 glyph bounds in font units, including spaces.
        // A huge fixed FontBBox makes text selection extend off the page even
        // though the painted outlines are inside the page. Round outward so
        // this dictionary never clips a glyph when its d1 metrics are rounded.
        let limits:[CGFloat]=[
            floor(glyphs.map{$0.bounds.minX}.min() ?? 0),
            floor(glyphs.map{$0.bounds.minY}.min() ?? 0),
            ceil(glyphs.map{$0.bounds.maxX}.max() ?? 0),
            ceil(glyphs.map{$0.bounds.maxY}.max() ?? 0)
        ]
        let fontBBox=limits.map{Self.n($0)}.joined(separator:" ")
        return add("<< /Type /Font /Subtype /Type3 /FontBBox [\(fontBBox)] /FontMatrix [0.001 0 0 0.001 0 0] /CharProcs << \(charProcs) >> /Encoding << /Type /Encoding /Differences [1 \(names)] >> /FirstChar 1 /LastChar \(glyphs.count) /Widths [\(widths)] /Resources << >> /ToUnicode \(mapping) 0 R >>")
    }
    func finish(snapshot:XL31PublicationSnapshot)throws->Data {
        guard page==nil,pages.count==12,!banks.isEmpty else{throw XL31PublicationError.invalidPDF}
        let catalog=reserve(),pageTree=reserve()
        let fontIDs=banks.map{fontObject($0)}
        let fonts=fontIDs.enumerated().map{"/F\($0.offset) \($0.element) 0 R"}.joined(separator:" ")
        var pageIDs:[Int]=[]
        for content in pages {
            let contentID=stream(content)
            let p=add("<< /Type /Page /Parent \(pageTree) 0 R /MediaBox [0 0 595 842] /Resources << /Font << \(fonts) >> >> /Contents \(contentID) 0 R >>")
            pageIDs.append(p)
        }
        set(pageTree,"<< /Type /Pages /Count 12 /Kids [\(pageIDs.map{"\($0) 0 R"}.joined(separator:" "))] >>")
        set(catalog,"<< /Type /Catalog /Pages \(pageTree) 0 R >>")
        let title=Self.hex("玄理阁 · "+snapshot.name+" · 专业命书")
        let info=add("<< /Title <FEFF\(title)> /Author <FEFF\(Self.hex("玄理阁"))> /Subject <FEFF\(Self.hex("传统文化排盘资料候选"))> /Keywords (personID=\(snapshot.owner.uuidString);snapshotSHA256=\(snapshot.fingerprint);tier=professional) >>")
        var data=Data("%PDF-1.4\n".utf8)
        data.append(contentsOf:[0x25,0xE2,0xE3,0xCF,0xD3,0x0A])
        var offsets=[0]
        for (i,object) in objects.enumerated(){
            guard !object.isEmpty else{throw XL31PublicationError.invalidPDF}
            offsets.append(data.count)
            data.append(Data("\(i+1) 0 obj\n".utf8));data.append(object);data.append(Data("\nendobj\n".utf8))
        }
        let xref=data.count
        data.append(Data("xref\n0 \(offsets.count)\n0000000000 65535 f \n".utf8))
        for offset in offsets.dropFirst(){data.append(Data((String(format:"%010lld",Int64(offset))+" 00000 n \n").utf8))}
        data.append(Data("trailer\n<< /Size \(offsets.count) /Root \(catalog) 0 R /Info \(info) 0 R >>\nstartxref\n\(xref)\n%%EOF\n".utf8))
        return data
    }
}
