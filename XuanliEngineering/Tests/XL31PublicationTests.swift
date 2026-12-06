import XCTest
import PDFKit
import UIKit
@testable import XuanliEngineering

final class XL31PublicationTests:XCTestCase {
    @MainActor func testTwelvePagesPosterAndSameNameOwnership()throws{
        let date=Date(timeIntervalSince1970:946684800)
        let p=XLProfile(id:UUID(),name:"出版验证"),q=XLProfile(id:UUID(),name:"出版验证")
        let a=XL22Birth(owner:p.id,clock:date,gender:"M",longitude:nil)
        let b=XL22Birth(owner:q.id,clock:date.addingTimeInterval(86400*40),gender:"F",longitude:107.8)
        let asOf=Date(timeIntervalSince1970:1796428800)
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString,isDirectory:true)
        defer{try? FileManager.default.removeItem(at:root)}
        XCTAssertThrowsError(try XL31PublicationSnapshot(profile:p,birth:b,asOf:asOf))
        let s=try XL31PublicationSnapshot(profile:p,birth:a,asOf:asOf),t=try XL31PublicationSnapshot(profile:q,birth:b,asOf:asOf)
        XCTAssertEqual(s.pillars,BaziEngine.paipan(clock:a.clock,gender:a.gender,longitude:a.longitude).pillars)
        XCTAssertEqual(t.pillars,BaziEngine.paipan(clock:b.clock,gender:b.gender,longitude:b.longitude).pillars)
        XCTAssertNotEqual(s.pillars,t.pillars);XCTAssertNotEqual(s.fingerprint,t.fingerprint)
        // Assert the original page content, exact section data and directory independently
        // against the verified 32B API for each owner's own birth inputs.
        for (snap,profile,birth) in [(s,p,a),(t,q,b)] {
            var cal=Calendar(identifier:.gregorian);cal.timeZone=TimeZone(secondsFromGMT:28800)!
            let year=cal.component(.year,from:asOf)
            let cross=try XL32CrossCalculation.calculate(profile:profile,birth:birth,referenceYear:year)
            let bz=BaziEngine.paipan(clock:birth.clock,gender:birth.gender,longitude:birth.longitude)
            XCTAssertEqual(cross.owner,snap.owner);XCTAssertEqual(cross.pillars,snap.pillars)
            XCTAssertEqual(snap.elementPercents,bz.wuxingPercents.map{Double($0)})
            XCTAssertEqual(snap.posterPillarDetails,bz.pillars.indices.map{i in
                ["十神："+bz.stemShiShen[i],"星运："+bz.diShi[i],"纳音："+bz.naYin[i],"藏干："+bz.hideGan[i].joined(separator:"、")]
            })
            XCTAssertEqual(snap.posterSummary,["日主："+bz.rizhu+"    旬空："+bz.xunKong,
                "胎元："+bz.taiYuan+"    胎息："+bz.taiXi+"    命宫："+bz.mingGong,
                "起运："+bz.qiyunDirection+"    "+bz.qiyunDate])
            XCTAssertNotNil(UIImage(named:XL31Publication.posterArtworkName))
            let heads=["年柱","月柱","日柱","时柱"]
            let old4=heads.indices.map{i in
                heads[i]+"  "+bz.pillars[i]+"  干十神："+bz.stemShiShen[i]+"  星运："+bz.diShi[i]+"  纳音："+bz.naYin[i]
            }+["日主："+bz.rizhu,"日柱旬空："+bz.xunKong]
            let old5=heads.indices.map{i in
                heads[i]+"  藏干："+bz.hideGan[i].joined(separator:"、")+"  十神："+bz.hideShiShen[i].joined(separator:"、")
            }+["藏干及十神直接取自引擎，非性格判断。"]
            let old6=snap.elements+["权重口径：天干各1，藏干本气1／中气0.5／余气0.3；归一化。","该占比是规则数据，不是人体健康或命运评分。"]
            let old7=["胎元："+bz.taiYuan,"胎息："+bz.taiXi,"命宫："+bz.mingGong,"身宫："+bz.shenGong,"起运方向："+bz.qiyunDirection,"起运日期："+bz.qiyunDate]
            let headings=["职业","财运","婚姻","健康"]
            let titles=["命书 · 专业排盘资料","目录","生辰与排盘口径","四柱细盘","藏干与十神","五行结构","胎元、胎息及命身宫","大运序列","流年干支序列","紫微十二宫 · 上","紫微十二宫 · 下","原典引用与边界"]
            XCTAssertEqual(snap.pages.map(\.number),Array(1...12))
            XCTAssertEqual(snap.pages.map(\.title),titles)
            let empty="个人回测：　（缺少经核验证据，留空）"
            func n(_ k:String)throws->String{String(try XCTUnwrap(cross.counts[k]))}
            func flag(_ k:String)throws->String{try XCTUnwrap(cross.flags[k]) ? "是":"否"}
            func b(_ k:String)throws->String{try XCTUnwrap(cross.branches[k])}
            func stars(_ k:String)throws->String{
                let v=try XCTUnwrap(cross.stars[k]);return v.isEmpty ? "无":v.joined(separator:"、")
            }
            let careerCounts="32B传统规则计数：官杀\(try n("guan"))、印\(try n("yin"))、食伤\(try n("shi"))、财\(try n("cai"))。"
            let careerMonth="月令本气十神：\(try b("monthSS"))；禄刃规则命中：\(try flag("jianLu"))。"
            let financeCounts="32B传统规则计数：财星\(try n("cai"))；财库支\(try b("ku"))、出现\(try n("ku"))处。"
            let financeStars="财帛宫化禄：\(try stars("luCai"))；田宅宫化禄：\(try stars("luTian"))；财帛宫化忌：\(try stars("jiCai"))。"
            let marriageCounts="32B传统规则计数：配偶星\(try n("spouse"))；本气根规则命中：\(try flag("spouseRoot"))。"
            let marriageRelation="日支：\(try b("day"))；最强日支关系权重：\(try n("relationWeight"))。"
            let wx=["木","火","土","金","水"]
            let percent=String(format:"%.1f%%",locale:Locale(identifier:"en_US_POSIX"),cross.weakestElementPercent)
            let expected:[[String]]=[
                ["职业",careerCounts,careerMonth,"官禄宫主星："+(try stars("guan"))+"。",empty,"仅列传统术语及计算数据，不推断职业方向、收入或升迁。"],
                ["财运",financeCounts,"财星本气根规则命中："+(try flag("caiRoot"))+"。",financeStars,empty,"不推断收益、损失或应期，不作为投资、借贷或置产依据。"],
                ["婚姻",marriageCounts,marriageRelation,"夫妻宫主星：\(try stars("fu"))；化忌：\(try stars("jiFu"))。",empty,"仅列规则标签，不推断婚期、伴侣特征或关系结果。"],
                ["健康","32B传统五行结构最小占比："+wx[cross.weakestElementIndex]+" "+percent+"。","该数值是排盘权重，不是生理指标、体质测量或疾病风险评分。",empty,"不以命理推断疾病、器官功能或治疗方案。","如有症状或健康疑问，请咨询正规医疗机构；出现紧急症状应及时就医。"]
            ]
            for (i,base) in [old4,old5,old6,old7].enumerated(){
                let page=snap.pages[i+3]
                XCTAssertEqual(page.lines,base.filter{!$0.isEmpty}+expected[i],"Page \(page.number) must preserve all old lines and append only approved section")
                XCTAssertEqual(page.lines.filter{$0==headings[i]}.count,1)
                XCTAssertEqual(page.lines.filter{$0==empty}.count,1)
            }
            var expectedTOC=[String]()
            for page in snap.pages where page.number != 2 {
                expectedTOC.append("\(page.number)  "+page.title)
                if (4...7).contains(page.number){expectedTOC.append("\(page.number)  "+headings[page.number-4])}
            }
            XCTAssertEqual(snap.pages[1].lines,expectedTOC)
            XCTAssertEqual(snap.pages[1].lines.count,15)
            let x=XL22BaziLegacyReading.posterXiJi(chart:bz)
            XCTAssertTrue(snap.pages[7].lines.contains("调候优先喜用："+XL22BaziLegacyReading.elements(x.xi)+"；忌："+XL22BaziLegacyReading.elements(x.ji)))
            XCTAssertEqual(Array(snap.pages[7].lines.suffix(XL22PublicationReading.lines(bz).count)),XL22PublicationReading.lines(bz))
        }

        XCTAssertThrowsError(try XL31Publication.export(s,expectedOwner:q.id,root:root))
        let x=try XL31Publication.export(s,expectedOwner:p.id,root:root,diagnosticFixture:true)
        let y=try XL31Publication.export(t,expectedOwner:q.id,root:root,diagnosticFixture:true)
        XCTAssertNotEqual(x.pdf,y.pdf);XCTAssertNotEqual(x.poster,y.poster)
        XCTAssertNotEqual(XL31PublicationSnapshot.sha(try Data(contentsOf:x.poster)),XL31PublicationSnapshot.sha(try Data(contentsOf:y.poster)))
        XCTAssertEqual(x.pdf.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent,p.id.uuidString)
        XCTAssertEqual(y.pdf.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent,q.id.uuidString)
        for (files,snap,other) in [(x,s,t),(y,t,s)]{
            let pdf=try Data(contentsOf:files.pdf),png=try Data(contentsOf:files.poster),manifest=try Data(contentsOf:files.manifest)
            let doc=try XCTUnwrap(PDFDocument(data:pdf))
            XCTAssertEqual(doc.pageCount,12)
            try XL31Publication.verifyPDF(pdf,snapshot:snap)
            XCTAssertThrowsError(try XL31Publication.verifyPDF(pdf,snapshot:other))
            let receipt=try JSONDecoder().decode(XL31PublicationManifest.self,from:manifest)
            XCTAssertEqual(receipt.ownerUUID,snap.owner.uuidString)
            XCTAssertEqual(receipt.pages,snap.pages);XCTAssertEqual(receipt.pageCount,12)
            XCTAssertEqual(receipt.pdfSHA256,XL31PublicationSnapshot.sha(pdf))
            XCTAssertEqual(receipt.posterSHA256,XL31PublicationSnapshot.sha(png))
            XCTAssertEqual(receipt.sourceIDs,XLClassicsSeed.entries.map(\.id))
            XCTAssertEqual(receipt.sourceIDs.count,3)
            XCTAssertEqual(receipt.posterPixels,[1800,2700]);XCTAssertFalse(receipt.visualApproved)
            let image=try XCTUnwrap(UIImage(data:png)?.cgImage)
            XCTAssertEqual(image.width,1800);XCTAssertEqual(image.height,2700)
            let toc=XL31Publication.normalized(try XCTUnwrap(doc.page(at:1)?.string))
            for page in snap.pages{
                let pdfPage=try XCTUnwrap(doc.page(at:page.number-1))
                let raw=try XCTUnwrap(pdfPage.string)
                let radicals=raw.unicodeScalars.filter{(0x2E80...0x2EFF).contains($0.value) || (0x2F00...0x2FD5).contains($0.value)}
                XCTAssertTrue(radicals.isEmpty,"Raw PDF text contains radical codepoints on page \(page.number)")
                XCTAssertFalse(raw.contains(String(snap.fingerprint.prefix(12))))
                let text=XL31Publication.normalized(raw)
                XCTAssertTrue(text.contains(XL31Publication.normalized(page.title)))
                XCTAssertTrue(text.contains(XL31Publication.normalized("第 \(page.number) 页 / 共 12 页")))
                XCTAssertTrue(page.lines.allSatisfy{text.contains(XL31Publication.normalized($0))})
                print("XL31_F_RAW_PAGE owner=\(snap.owner) page=\(page.number) radical_count=\(radicals.count) raw_sha=\(XL31PublicationSnapshot.sha(Data(raw.utf8)))")
                let rawAttachment=XCTAttachment(data:Data(raw.utf8),uniformTypeIdentifier:"public.plain-text")
                rawAttachment.name="XL31F-\(snap.owner)-raw-text-\(page.number)"
                rawAttachment.lifetime = .keepAlways;add(rawAttachment)
                XCTAssertFalse(text.contains(other.owner.uuidString))
                if page.number != 2 {XCTAssertTrue(toc.contains(XL31Publication.normalized("\(page.number)  "+page.title)))}
                if let heading=[4:"职业",5:"财运",6:"婚姻",7:"健康"][page.number]{
                    XCTAssertTrue(toc.contains(XL31Publication.normalized("\(page.number)  "+heading)))
                    XCTAssertTrue(text.contains(XL31Publication.normalized(heading)))
                    XCTAssertTrue(text.contains(XL31Publication.normalized("个人回测：　（缺少经核验证据，留空）")))
                    print("XL31_F_SECTION owner=\(snap.owner) page=\(page.number) title=\(heading) original_content=pass values=pass toc=pass extracted=pass")
                }
                let preview=pdfPage.thumbnail(of:CGSize(width:1190,height:1684),for:.mediaBox)
                let a=XCTAttachment(image:preview);a.name="XL31F-\(snap.owner)-page-\(page.number)";a.lifetime = .keepAlways;add(a)
            }
            for (name,bytes,type) in [("professional",pdf,"com.adobe.pdf"),("poster-3x",png,"public.png"),("manifest",manifest,"public.json")]{
                let a=XCTAttachment(data:bytes,uniformTypeIdentifier:type);a.name="XL31F-\(snap.owner)-"+name;a.lifetime = .keepAlways;add(a)
            }
            print("XL31_F_RECEIPT owner=\(snap.owner) pages=\(doc.pageCount) toc=pass text=pass poster=\(image.width)x\(image.height) pdf_sha=\(receipt.pdfSHA256) png_sha=\(receipt.posterSHA256) sources=\(receipt.sourceIDs.joined(separator:",")) visual_approved=false")
        }
    }
}
