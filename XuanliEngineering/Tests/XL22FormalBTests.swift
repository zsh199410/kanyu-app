import XCTest
import PDFKit
import UIKit
import CryptoKit
@testable import XuanliEngineering
final class XL22FormalBTests:XCTestCase{
    @MainActor func testRealZiweiQimenAndIsolation()async throws{
        let url=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:url)}
        let store=XLDataStore(root:url)
        let a=try await store.createProfile(name:"A"),b=try await store.createProfile(name:"B")
        let d=try XCTUnwrap(XL22Model.parseClock("1990-01-01 12:00"))
        try await store.saveBirth(XL22Birth(owner:a.id,clock:d,gender:"M",longitude:nil),owner:a.id)
        let q=XL22QimenInput(owner:a.id,clock:d,longitude:nil,method:"chaibu",jigong:"kun2",angan:true)
        try await store.saveQimen(q,owner:a.id)
        let missing=try await store.qimenInput(owner:b.id);XCTAssertNil(missing)
        let model=XL22Model(store:store,preferences:UserDefaults(suiteName:UUID().uuidString)!)
        await model.select(a.id)
        XCTAssertEqual(model.ziwei?.palaces.count,12)
        XCTAssertEqual(model.ziwei?.mingGong,ZiweiEngine.chart(clock:d,gender:"M",longitude:nil).mingGong)
        XCTAssertEqual(model.qimen?.slots.count,9)
        XCTAssertEqual(model.qimen?.receipt,QimenEngine.chart(for:d)?.receiptText())
        await model.select(b.id);XCTAssertNil(model.ziwei);XCTAssertNil(model.qimen)
        do{try await store.saveQimen(q,owner:b.id);XCTFail("wrong owner accepted")}catch{}
    }
    @MainActor func testMainQimenChartPDFContainsAllNineActualPalaces() throws {
        let d=try XCTUnwrap(XL22Model.parseClock("2026-11-07 08:00"))
        let input=XL22QimenInput(owner:UUID(),clock:d,longitude:nil,method:"chaibu",jigong:"kun2",angan:true)
        let result=try XCTUnwrap(XL22QimenResult.compute(input))
        let rows=XL22Qimen.reportRows(result)
        XCTAssertEqual(result.slots.count,9)
        XCTAssertEqual(rows.count,11)
        XCTAssertEqual(rows[0],result.title)
        XCTAssertEqual(rows[1],result.receipt)
        for (index,slot) in result.slots.enumerated(){
            let expected=slot.title+" "+[slot.star,slot.door,slot.god,slot.stems].compactMap{$0}.joined(separator:" ")
            XCTAssertEqual(rows[index+2],expected)
        }
        // Match the main page's actual export input, including newlines.
        let url=try XL22ChartPDF.make(owner:input.owner,title:"奇门九宫资料报告",rows:[rows.joined(separator:"\n")])
        defer{try? FileManager.default.removeItem(at:url)}
        let doc=try XCTUnwrap(PDFDocument(url:url))
        XCTAssertGreaterThan(doc.pageCount,0)
        let raw=try XCTUnwrap(doc.string)
        XCTAssertFalse(raw.contains("\u{FFFD}"))
        let text=raw.filter{!$0.isWhitespace}
        for row in rows.dropFirst(2){
            XCTAssertTrue(text.contains(row.filter{!$0.isWhitespace}),row)
        }
        for i in 0..<doc.pageCount{
            XCTAssertTrue(doc.page(at:i)?.string?.contains(input.owner.uuidString)==true)
        }
        let attachment=XCTAttachment(data:try Data(contentsOf:url),uniformTypeIdentifier:"com.adobe.pdf")
        attachment.name="formal-qimen-main-report.pdf";attachment.lifetime = .keepAlways;add(attachment)
    }

    @MainActor func testQimenCaseReportUsesExplicitPalaceAndUserFields() throws {
        let d=try XCTUnwrap(XL22Model.parseClock("2026-11-07 08:00"))
        let input=XL22QimenInput(owner:UUID(),clock:d,longitude:nil,method:"chaibu",jigong:"kun2",angan:true)
        let result=try XCTUnwrap(XL22QimenResult.compute(input))
        let slot=try XCTUnwrap(result.slots.first)
        let topic=try XCTUnwrap(XL22QimenCase.topics.first)
        let rows=XL22QimenCaseReportRows.make(result:result,slotID:slot.id,topic:topic,question:"用户问题测试",observation:"用户观察测试")
        XCTAssertTrue(rows.contains("用户填写问题：用户问题测试"))
        XCTAssertTrue(rows.contains("用户填写观察：用户观察测试"))
        XCTAssertTrue(rows.contains("核查宫位："+slot.title))
        XCTAssertTrue(rows.contains("起局依据："+result.receipt))
        XCTAssertTrue(XL22QimenCaseReportRows.make(result:result,slotID:"invalid",topic:topic,question:"用户问题测试",observation:"").isEmpty)
        XCTAssertTrue(XL22QimenCaseReportRows.make(result:result,slotID:slot.id,topic:topic,question:" ",observation:"").isEmpty)
        let url=try XL22ChartPDF.make(owner:input.owner,title:"奇门事项资料报告",rows:rows)
        defer{try? FileManager.default.removeItem(at:url)}
        let doc=try XCTUnwrap(PDFDocument(url:url))
        XCTAssertGreaterThan(doc.pageCount,0)
        XCTAssertTrue(doc.page(at:0)?.string?.contains(input.owner.uuidString)==true)
        let attachment=XCTAttachment(data:try Data(contentsOf:url),uniformTypeIdentifier:"com.adobe.pdf")
        attachment.name="formal-qimen-case-report.pdf";attachment.lifetime = .keepAlways;add(attachment)
    }
    @MainActor func testZiweiReportUsesActualTwelvePalacesAndExportsPDF() throws{
        let date=try XCTUnwrap(XL22Model.parseClock("1990-01-01 12:00"))
        let chart=ZiweiEngine.chart(clock:date,gender:"M",longitude:nil)
        let rows=XL22Ziwei.reportRows(chart)
        XCTAssertEqual(chart.palaces.count,12)
        for palace in chart.palaces{
            let prefix=palace.name+" "+String(ZiweiCore.DZ[palace.branch])+" · "
            let row=try XCTUnwrap(rows.first{$0.hasPrefix(prefix)},prefix)
            for star in palace.majors{XCTAssertTrue(row.contains(star.star),prefix)}
            for star in palace.minors{XCTAssertTrue(row.contains(star.star),prefix)}
        }
        let owner=UUID()
        let url=try XL22ChartPDF.make(owner:owner,title:"紫微斗数资料报告",rows:rows)
        defer{try? FileManager.default.removeItem(at:url)}
        let doc=try XCTUnwrap(PDFDocument(url:url))
        XCTAssertGreaterThan(doc.pageCount,0)
        XCTAssertTrue(doc.page(at:0)?.string?.contains(owner.uuidString)==true)
        let attachment=XCTAttachment(data:try Data(contentsOf:url),uniformTypeIdentifier:"com.adobe.pdf")
        attachment.name="formal-ziwei-report.pdf";attachment.lifetime = .keepAlways;add(attachment)
    }

    @MainActor func testIndependentZiweiAndQimenPostersUseActualOwnerAndPalaces() throws{
        let owner=UUID(),other=UUID()
        let date=try XCTUnwrap(XL22Model.parseClock("1990-01-01 12:00"))
        let birth=XL22Birth(owner:owner,clock:date,gender:"M",longitude:nil)
        let chart=ZiweiEngine.chart(clock:date,gender:birth.gender,longitude:birth.longitude)
        let z=try XCTUnwrap(XL22ChartPosterSnapshot.ziwei(owner:owner,birth:birth,chart:chart))
        XCTAssertNil(XL22ChartPosterSnapshot.ziwei(owner:other,birth:birth,chart:chart))
        XCTAssertEqual(z.cells.count,12)
        for (cell,p) in zip(z.cells,chart.palaces){
            XCTAssertEqual(cell.id,String(p.branch))
            XCTAssertTrue(cell.title.contains(p.name))
            for star in p.majors{XCTAssertTrue(cell.lines[0].contains(star.star))}
            for star in p.minors{XCTAssertTrue(cell.lines[1].contains(star.star))}
            if p.minors.isEmpty{XCTAssertEqual(cell.lines[1],"辅星：—")}
            if p.majors.isEmpty{XCTAssertEqual(cell.lines[0],"主星：—")}
        }
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString,isDirectory:true)
        defer{try? FileManager.default.removeItem(at:root)}
        XCTAssertThrowsError(try XL22ChartPoster.make(z,expectedOwner:other,root:root))
        var snapshots=[z]
        for method in ["chaibu","zhiyun","rijia"]{
            let input=XL22QimenInput(owner:owner,clock:date,longitude:nil,method:method,jigong:"kun2",angan:true)
            let result=try XCTUnwrap(XL22QimenResult.compute(input))
            let q=try XCTUnwrap(XL22ChartPosterSnapshot.qimen(owner:owner,input:input,result:result))
            XCTAssertNil(XL22ChartPosterSnapshot.qimen(owner:other,input:input,result:result))
            XCTAssertEqual(q.cells.map(\.id),["4","9","2","3","5","7","8","1","6"])
            for (cell,slot) in zip(q.cells,result.slots){
                XCTAssertEqual(cell.title,slot.title)
                func expected(_ value:String?,_ fallback:String="—")->String{
                    guard let value,!value.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else{return fallback}
                    return value
                }
                let day=method=="rijia",center=slot.id=="5"
                XCTAssertEqual(cell.lines,[
                    "星："+expected(slot.star,center && !day ? "—（寄宫）":"—"),
                    "门："+expected(slot.door,center ? "—（中五无门）":"—"),
                    "神："+(day ? "不适用（日家）":expected(slot.god,center ? "—（中五）":"—")),
                    (day ? "地盘干：":"干（天/地）：")+expected(slot.stems)])
                if day{XCTAssertNil(slot.god)}
            }
            if method=="rijia"{
                XCTAssertTrue(q.summary.contains("日家法：无值符、值使、八神及天盘干"))
                XCTAssertTrue(q.summary.contains("旬首、旬空、遁干落宫与暗干设置：本引擎不适用"))
            }else{XCTAssertTrue(q.summary.contains{$0.contains("暗干设置：已启用")})}
            snapshots.append(q)
        }
        var hashes=Set<String>()
        for (i,snap) in snapshots.enumerated(){
            let f=try XL22ChartPoster.make(snap,expectedOwner:owner,root:root)
            let png=try Data(contentsOf:f.png),manifest=try Data(contentsOf:f.manifest)
            let receipt=try JSONDecoder().decode(XL22ChartPoster.Receipt.self,from:manifest)
            XCTAssertEqual(f.owner,owner);XCTAssertEqual(receipt.snapshot,snap)
            XCTAssertEqual(f.png.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent,owner.uuidString)
            XCTAssertEqual(receipt.pngSHA256,SHA256.hash(data:png).map{String(format:"%02x",$0)}.joined())
            XCTAssertEqual(receipt.pixels,[1800,2700]);XCTAssertFalse(receipt.visualApproved)
            let cg=try XCTUnwrap(UIImage(data:png)?.cgImage)
            XCTAssertEqual(cg.width,1800);XCTAssertEqual(cg.height,2700)
            XCTAssertTrue(hashes.insert(receipt.pngSHA256).inserted)
            for (name,bytes,type) in [("poster",png,"public.png"),("manifest",manifest,"public.json")]{
                let attachment=XCTAttachment(data:bytes,uniformTypeIdentifier:type)
                attachment.name="formal-"+snap.kind+"-"+String(i)+"-"+name
                attachment.lifetime = .keepAlways;add(attachment)
            }
        }
    }

    @MainActor func testThreeMethods(){
        let d=XL22Model.parseClock("2026-11-07 08:00")!,id=UUID()
        for method in ["chaibu","zhiyun","rijia"]{
            let row=XL22QimenInput(owner:id,clock:d,longitude:107.8,method:method,jigong:"kun2",angan:true)
            XCTAssertEqual(XL22QimenResult.compute(row)?.slots.count,9,method)
        }
    }
}
