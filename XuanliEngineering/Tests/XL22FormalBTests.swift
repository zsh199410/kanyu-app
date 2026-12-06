import XCTest
import PDFKit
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

    @MainActor func testThreeMethods(){
        let d=XL22Model.parseClock("2026-11-07 08:00")!,id=UUID()
        for method in ["chaibu","zhiyun","rijia"]{
            let row=XL22QimenInput(owner:id,clock:d,longitude:107.8,method:method,jigong:"kun2",angan:true)
            XCTAssertEqual(XL22QimenResult.compute(row)?.slots.count,9,method)
        }
    }
}
