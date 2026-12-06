import XCTest
import PDFKit
@testable import XuanliEngineering
final class XL22FormalATests:XCTestCase{
    func testOriginalModelOfflineRAGUsesOnlyReviewedSources() throws{
        let chart="合成四柱：甲子 丙寅 戊辰 庚申"
        let result=try XL33LocalRAG.prepare(question:"五行",chart:chart,title:"八字解读")
        XCTAssertEqual(result.domain.rawValue,"八字")
        XCTAssertFalse(result.sources.isEmpty)
        XCTAssertTrue(result.sources.allSatisfy{source in XLClassicsSeed.entries.contains{ $0.id==source.id && $0.excerpt==source.excerpt && $0.title==source.title }})
        XCTAssertTrue(result.prompt.contains(chart))
        XCTAssertTrue(result.prompt.contains("工程解读规则（不是古籍引用）"))
        XCTAssertNotNil(result.citationPlan)
        let missing=try XL33LocalRAG.prepare(question:"zzqxxnonsense",chart:chart,title:"奇门事项")
        XCTAssertTrue(missing.sources.isEmpty)
        XCTAssertNil(missing.citationPlan)
        XCTAssertTrue(missing.prompt.contains("不得生成古籍引用"))
        XCTAssertTrue(missing.rules.contains{$0.contains("起局时间")})
        XCTAssertThrowsError(try XL33LocalRAG.prepare(question:" ",chart:chart,title:"八字"))
        XCTAssertThrowsError(try XL33LocalRAG.prepare(question:"五行",chart:String(repeating:"甲",count:4001),title:"八字"))
        XCTAssertEqual(try XL33LocalRAG.prepare(question:"五行",chart:chart,title:"紫微斗数").domain.rawValue,"紫微")
        XCTAssertEqual(try XL33LocalRAG.prepare(question:"五行",chart:chart,title:"堪舆户型").domain.rawValue,"堪舆")
    }
    @MainActor func testOwnerIsolationAndRealBazi() async throws{
        let url=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:url)}
        let store=XLDataStore(root:url)
        let a=try await store.createProfile(name:"A")
        let b=try await store.createProfile(name:"B")
        let d=try XCTUnwrap(XL22Model.parseClock("1990-01-01 12:00"))
        let row=XL22Birth(owner:a.id,clock:d,gender:"M",longitude:nil)
        try await store.saveBirth(row,owner:a.id)
        let saved=try await store.birth(owner:a.id)
        let missing=try await store.birth(owner:b.id)
        XCTAssertEqual(saved,row);XCTAssertNil(missing)
        do{try await store.saveBirth(row,owner:b.id);XCTFail("cross owner write accepted")}catch{}
        let actual=XL22Model.compute(row),old=BaziEngine.paipan(clock:d,gender:"M",longitude:nil)
        XCTAssertEqual(actual.pillars,old.pillars);XCTAssertEqual(actual.wuxingPercents,old.wuxingPercents)
        XCTAssertEqual(actual.pillars.count,4)
        let prefs=try XCTUnwrap(UserDefaults(suiteName:UUID().uuidString))
        let vm=XL22Model(store:store,preferences:prefs)
        await vm.restore();await vm.select(a.id)
        XCTAssertNotNil(vm.bazi);await vm.select(b.id);XCTAssertNil(vm.bazi);XCTAssertNil(vm.birth)
    }
    @MainActor func testStrictClock(){
        XCTAssertNil(XL22Model.parseClock("2026-02-30 12:00"));XCTAssertNil(XL22Model.parseClock("x"))
        XCTAssertNotNil(XL22Model.parseClock("2000-02-29 23:30"))
    }

    @MainActor func testLegacyBaziClimateFirstReferenceCase() throws {
        let d=try XCTUnwrap(XL22Model.parseClock("1990-01-01 12:00"))
        var chart=BaziEngine.paipan(clock:d,gender:"M",longitude:nil)
        // Synthetic inputs isolate the unchanged legacy classification rule.
        chart.rizhu="己";chart.monthPillar="丙子"
        chart.wuxingPercents=[10,10,50,15,15]
        let reading=XL22BaziLegacyReading.posterXiJi(chart:chart)
        XCTAssertEqual(reading.level,"偏强")
        XCTAssertEqual(reading.tongDang,60)
        XCTAssertEqual(reading.tiaoHou,[1,0])
        XCTAssertEqual(reading.xi,[0,1])
        XCTAssertEqual(reading.ji,[3,4])
        XCTAssertEqual(reading.neutral,[2])
        XCTAssertTrue(XL22BaziLegacyReading.climate(chart).contains("丙火为先，甲木次之"))
        chart.wuxingPercents=[20,20,25,15,20]
        let balanced=XL22BaziLegacyReading.posterXiJi(chart:chart)
        XCTAssertEqual(balanced.level,"中和")
        XCTAssertTrue(balanced.xi.isEmpty);XCTAssertTrue(balanced.ji.isEmpty)
        XCTAssertEqual(balanced.neutral,[0,1,2,3,4])
    }
    @MainActor func testLegacyBaziReadingFromRealCharts() throws {
        for clock in ["1990-01-01 12:00","2000-06-15 08:00","1985-03-20 16:00"] {
            let d=try XCTUnwrap(XL22Model.parseClock(clock))
            let chart=BaziEngine.paipan(clock:d,gender:"M",longitude:nil)
            let reading=XL22BaziLegacyReading.posterXiJi(chart:chart)
            XCTAssertTrue(["偏强","偏弱","中和"].contains(reading.level))
            XCTAssertTrue(reading.tongDang.isFinite)
            let pattern=XL22BaziLegacyReading.pattern(chart)
            XCTAssertFalse(pattern.name.isEmpty);XCTAssertFalse(pattern.evidence.isEmpty);XCTAssertFalse(pattern.check.isEmpty)
            XCTAssertFalse(XL22BaziLegacyReading.climate(chart).isEmpty)
            for i in chart.dayunGanZhi.indices {
                XCTAssertTrue(["喜","忌","中性"].contains(XL22BaziLegacyReading.dayunMark(chart:chart,index:i)))
            }
        }
    }

    @MainActor func testZhuanwangAndYearsLegacyReference() throws {
        let pure=Zhuanwang.check(pillars:["甲寅","乙卯","甲寅","乙卯"],dayStem:"甲")
        XCTAssertEqual(pure.verdict,"真成")
        XCTAssertTrue(pure.cond1);XCTAssertTrue(pure.cond2);XCTAssertEqual(pure.cond3,"无逆")
        let reverse=Zhuanwang.check(pillars:["庚申","乙卯","甲寅","乙卯"],dayStem:"甲")
        XCTAssertEqual(reverse.cond3,"强逆")
        let d=try XCTUnwrap(XL22Model.parseClock("1990-01-01 12:00"))
        let chart=BaziEngine.paipan(clock:d,gender:"M",longitude:nil)
        let years=XL22BaziLegacyReading.nextThreeYears(chart:chart)
        XCTAssertEqual(years.count,3)
        XCTAssertEqual(years.map{$0.year},Array(Calendar.current.component(.year,from:Date())..<(Calendar.current.component(.year,from:Date())+3)))
        for year in years {
            XCTAssertEqual(year.ganzhi,BaziChart.yearGanZhi(year.year))
            XCTAssertEqual(year.stemSS,BaziTables.shiShen(day:chart.rizhu.first!,stem:year.ganzhi.first!))
            XCTAssertTrue(["喜","忌","中性"].contains(year.mark))
        }
    }

    @MainActor func testLegacyTopicEvidenceAndYearSource() throws {
        let clock=try XCTUnwrap(XL22Model.parseClock("1990-01-01 12:00"))
        let chart=BaziEngine.paipan(clock:clock,gender:"M",longitude:nil)
        let topics=XL22BaziLegacyReading.dimensions(chart)
        XCTAssertEqual(topics.count,25)
        XCTAssertEqual(Set(topics.map{$0.title}).count,25)
        XCTAssertTrue(topics.allSatisfy{!$0.conclusion.isEmpty && $0.links.count>=2})
        XCTAssertTrue(topics.contains{$0.title=="性格性情"})
        XCTAssertTrue(topics.contains{$0.title=="如何化解（破局调理）"})
        let year=XL22BaziLegacyReading.YearEngine.report(chart:chart,year:2026)
        XCTAssertEqual(year.gz,BaziChart.yearGanZhi(2026))
        XCTAssertFalse(year.lines.isEmpty)
    }

    func testIndependentStrengthEvidenceFromPillars() throws {
        let supported=try XCTUnwrap(XL22StrengthEvidence.compute(pillars:["甲寅","乙卯","甲子","壬申"]))
        XCTAssertEqual(supported.dayElement,"木")
        XCTAssertEqual(supported.monthStem,"乙")
        XCTAssertEqual(supported.monthRole,"劫财")
        XCTAssertEqual(supported.mainRoots,[0,1])
        XCTAssertEqual(supported.residualRoots,[])
        XCTAssertEqual(supported.supportStems,[0,1,3])
        XCTAssertEqual(supported.supportRoles,["比肩","劫财","偏印"])
        let noMainRoot=try XCTUnwrap(XL22StrengthEvidence.compute(pillars:["庚申","丙午","甲戌","辛酉"]))
        XCTAssertEqual(noMainRoot.monthRole,"伤官")
        XCTAssertTrue(noMainRoot.mainRoots.isEmpty)
        XCTAssertTrue(noMainRoot.residualRoots.isEmpty)
        XCTAssertTrue(noMainRoot.supportStems.isEmpty)
        let weakRoots=try XCTUnwrap(XL22StrengthEvidence.compute(pillars:["戊辰","己未","甲午","庚申"]))
        XCTAssertEqual(weakRoots.residualRoots,[0,1])
        XCTAssertNil(XL22StrengthEvidence.compute(pillars:["甲寅"]))
        XCTAssertNil(XL22StrengthEvidence.compute(pillars:["甲寅","乙卯","甲子","XY"]))
    }

    @MainActor func testSavedSurveyAndCaseAreOwnerAndInputBound() async throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:root)}
        let store=XLDataStore(root:root)
        let a=try await store.createProfile(name:"A")
        let b=try await store.createProfile(name:"B")
        let input=XL22KanyuInput(owner:a.id,year:2024,mode:"true_manual",heading:180,correction:nil,latitude:nil,longitude:nil,epoch:nil)
        try await store.saveKanyu(input,owner:a.id)
        let plan=XL22FloorPlan(owner:a.id,input:input,scene:"住宅",image:nil,marks:[],updated:Date())
        try await store.saveFloorPlan(plan,owner:a.id)
        let stored=try await store.floorPlan(owner:a.id)
        let other=try await store.floorPlan(owner:b.id)
        XCTAssertEqual(stored,plan);XCTAssertNil(other)
        do{try await store.saveFloorPlan(plan,owner:b.id);XCTFail("cross-owner floor plan accepted")}catch{}
        let changed=XL22KanyuInput(owner:a.id,year:2024,mode:"true_manual",heading:90,correction:nil,latitude:nil,longitude:nil,epoch:nil)
        try await store.saveKanyu(changed,owner:a.id)
        do{try await store.saveFloorPlan(plan,owner:a.id);XCTFail("stale chart accepted")}catch{}
        let date=try XCTUnwrap(XL22Model.parseClock("2026-12-06 12:00"))
        let q=XL22QimenInput(owner:a.id,clock:date,longitude:nil,method:"chaibu",jigong:"kun2",angan:true)
        try await store.saveQimen(q,owner:a.id)
        let record=XL22QimenCase(owner:a.id,input:q,topic:"工作",question:"记录测试",observation:"观察",palace:4,updated:Date())
        try await store.saveQimenCase(record,owner:a.id)
        let qSaved=try await store.qimenCase(owner:a.id)
        let qOther=try await store.qimenCase(owner:b.id)
        XCTAssertEqual(qSaved,record);XCTAssertNil(qOther)
        do{try await store.saveQimenCase(record,owner:b.id);XCTFail("cross-owner case accepted")}catch{}
        try await store.removeQimenCase(owner:a.id)
        try await store.removeFloorPlan(owner:a.id)
        let clearedQ=try await store.qimenCase(owner:a.id)
        let clearedPlan=try await store.floorPlan(owner:a.id)
        XCTAssertNil(clearedQ);XCTAssertNil(clearedPlan)
    }

    @MainActor func testVisibleObservationOwnerBoundAndInvalidPoints() async throws{
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:root)}
        let store=XLDataStore(root:root)
        let a=try await store.createProfile(name:"A")
        let b=try await store.createProfile(name:"B")
        let point=XL31VisiblePoint(label:"腕点",x:0.3,y:0.4,detectorConfidence:0.9)
        let row=XL31Observation(id:UUID(),owner:a.id,kind:.hand,photoSHA256:String(repeating:"a",count:64),points:[point],captureQuality:nil,manualTrace:[],method:"Apple Vision · 待人工核对")
        // Storage fixture only, not a simulated positive photo detection.
        try await store.saveObservation(row,owner:a.id)
        let first=try await store.observations(owner:a.id)
        let second=try await store.observations(owner:b.id)
        XCTAssertEqual(first.map{$0.id},[row.id]);XCTAssertTrue(second.isEmpty)
        do{try await store.saveObservation(row,owner:b.id);XCTFail("cross-owner observation accepted")}catch{}
        XCTAssertFalse(XL31VisiblePoint(label:"腕点",x:1.2,y:0.4,detectorConfidence:0.9).valid)
        XCTAssertThrowsError(try row.confirmingTrace([CGPoint(x:0.1,y:0.1)]))
        try await store.removeObservation(row.id,owner:a.id)
        let cleared=try await store.observations(owner:a.id)
        XCTAssertTrue(cleared.isEmpty)
    }

    @MainActor func testChartPDFCreatesVerifiedLocalFile() throws {
        let owner=UUID()
        let rows=(0..<100).map{"资料 "+String($0)+" · "+String(repeating:"甲子乙丑",count:12)}
        let url=try XL22ChartPDF.make(owner:owner,title:"资料报告",rows:rows)
        defer{try? FileManager.default.removeItem(at:url)}
        let doc=try XCTUnwrap(PDFDocument(url:url))
        XCTAssertGreaterThan(doc.pageCount,1)
        XCTAssertTrue(doc.page(at:0)?.string?.contains(owner.uuidString)==true)
        XCTAssertThrowsError(try XL22ChartPDF.make(owner:owner,title:"",rows:rows))
        for i in 0..<doc.pageCount{
            XCTAssertTrue(doc.page(at:i)?.string?.contains(owner.uuidString)==true,"Page \(i+1) owner")
        }
        let longTitle=String(repeating:"命局资料",count:18)
        let wrapped=try XL22ChartPDF.make(owner:owner,title:longTitle,rows:["实际资料末尾核验"])
        defer{try? FileManager.default.removeItem(at:wrapped)}
        let wrappedDoc=try XCTUnwrap(PDFDocument(url:wrapped))
        let wrappedPage=try XCTUnwrap(wrappedDoc.page(at:0))
        let extracted=try XCTUnwrap(wrappedPage.string).filter{!$0.isWhitespace}
        XCTAssertTrue(extracted.contains(longTitle))
        XCTAssertTrue(extracted.contains("实际资料末尾核验"))
        let attachment=XCTAttachment(data:try Data(contentsOf:wrapped),uniformTypeIdentifier:"com.adobe.pdf")
        attachment.name="formal-long-title-layout.pdf";attachment.lifetime = .keepAlways;add(attachment)
    }

    @MainActor func testBaziReportUsesCurrentChartEvidence() throws {
        let d=try XCTUnwrap(XL22Model.parseClock("1990-01-01 12:00"))
        let chart=BaziEngine.paipan(clock:d,gender:"M",longitude:nil)
        let rows=XL22BaziReportRows.make(chart)
        XCTAssertTrue(rows.contains("四柱："+chart.pillars.joined(separator:" · ")))
        XCTAssertTrue(rows.contains("日主："+chart.rizhu))
        XCTAssertEqual(rows.filter{$0.hasPrefix("藏干十神：")}.count,4)
        XCTAssertEqual(rows.filter{$0.hasPrefix("大运 ")}.count,chart.dayunGanZhi.count)
        XCTAssertEqual(rows.filter{$0.hasPrefix("流年 ")}.count,3)
        let reading=XL22BaziLegacyReading.posterXiJi(chart:chart)
        XCTAssertTrue(rows.contains{$0.hasPrefix("旧版扶抑初判："+reading.level)})
        let owner=UUID()
        let url=try XL22ChartPDF.make(owner:owner,title:"八字命局资料报告",rows:rows)
        defer{try? FileManager.default.removeItem(at:url)}
        let doc=try XCTUnwrap(PDFDocument(url:url))
        XCTAssertGreaterThan(doc.pageCount,0)
        XCTAssertTrue(doc.page(at:0)?.string?.contains(owner.uuidString)==true)
        let attachment=XCTAttachment(data:try Data(contentsOf:url),uniformTypeIdentifier:"com.adobe.pdf")
        attachment.name="formal-bazi-report.pdf";attachment.lifetime = .keepAlways;add(attachment)
    }

    @MainActor func testMainKanyuChartPDFContainsActualFlyingStarsAndBearing() throws {
        let owner=UUID()
        let input=XL22KanyuInput(owner:owner,year:2024,mode:"true_manual",heading:180,correction:nil,latitude:nil,longitude:nil,epoch:nil)
        let result=try XCTUnwrap(XL22KanyuResult.compute(input))
        let rows=XL22Kanyu.reportRows(result)
        XCTAssertEqual(rows.first,result.summary)
        XCTAssertTrue(rows.contains("建成年 2024"))
        let url=try XL22ChartPDF.make(owner:owner,title:"堪舆坐向资料报告",rows:rows)
        defer{try? FileManager.default.removeItem(at:url)}
        let doc=try XCTUnwrap(PDFDocument(url:url))
        XCTAssertGreaterThan(doc.pageCount,0)
        let raw=try XCTUnwrap(doc.string)
        XCTAssertFalse(raw.contains("\u{FFFD}"))
        let text=raw.filter{!$0.isWhitespace}
        XCTAssertTrue(text.contains(result.summary.filter{!$0.isWhitespace}))
        for palace in FengshuiEngine.displayPalaces{
            let base=try XCTUnwrap(result.chart.base[palace])
            let mountain=try XCTUnwrap(result.chart.mtn[palace])
            let face=try XCTUnwrap(result.chart.face[palace])
            let expected=palace+"宫 · 运 "+String(base)+" · 山 "+String(mountain)+" · 向 "+String(face)+" · "+(result.eight[palace] ?? "无八宅项")
            XCTAssertTrue(rows.contains(expected),palace)
            XCTAssertTrue(text.contains(expected.filter{!$0.isWhitespace}),palace)
        }
        for i in 0..<doc.pageCount{
            XCTAssertTrue(doc.page(at:i)?.string?.contains(owner.uuidString)==true)
        }
        let attachment=XCTAttachment(data:try Data(contentsOf:url),uniformTypeIdentifier:"com.adobe.pdf")
        attachment.name="formal-kanyu-main-report.pdf";attachment.lifetime = .keepAlways;add(attachment)
    }

    @MainActor func testProfessionalKanyuPDFPreservesNinePalacesAndSharedClimate()throws{
        let owner=UUID(),other=UUID()
        let input=XL22KanyuInput(owner:owner,year:2024,mode:"true_manual",heading:180,correction:nil,latitude:nil,longitude:nil,epoch:nil)
        let result=try XCTUnwrap(XL22KanyuResult.compute(input))
        let date=try XCTUnwrap(XL22Model.parseClock("1990-01-01 12:00"))
        let birth=XL22Birth(owner:owner,clock:date,gender:"M",longitude:nil)
        let chart=BaziEngine.paipan(clock:date,gender:"M",longitude:nil)
        let snap=try XCTUnwrap(XL22KanyuPublicationSnapshot.make(owner:owner,result:result,birth:birth,chart:chart))
        XCTAssertNil(XL22KanyuPublicationSnapshot.make(owner:other,result:result,birth:birth,chart:chart))
        XCTAssertEqual(snap.cells.map(\.palace),FengshuiEngine.displayPalaces)
        XCTAssertEqual(Array(snap.rows.prefix(XL22Kanyu.reportRows(result).count)),XL22Kanyu.reportRows(result))
        for c in snap.cells{
            XCTAssertEqual(c.base,result.chart.base[c.palace].map(String.init))
            XCTAssertEqual(c.mountain,result.chart.mtn[c.palace].map(String.init))
            XCTAssertEqual(c.face,result.chart.face[c.palace].map(String.init))
        }
        let x=XL22BaziLegacyReading.posterXiJi(chart:chart)
        let shared="调候优先喜用："+XL22BaziLegacyReading.elements(x.xi)+"；忌："+XL22BaziLegacyReading.elements(x.ji)
        XCTAssertTrue(snap.rows.contains(shared))
        let missing=try XCTUnwrap(XL22KanyuPublicationSnapshot.make(owner:owner,result:result,birth:nil,chart:nil))
        XCTAssertFalse(missing.rows.contains(shared))
        XCTAssertThrowsError(try XL22ChartPDF.make(owner:other,title:"堪舆坐向专业报告",rows:snap.rows,kanyu:snap))
        let url=try XL22ChartPDF.make(owner:owner,title:"堪舆坐向专业报告",rows:snap.rows,kanyu:snap)
        defer{try? FileManager.default.removeItem(at:url)}
        let doc=try XCTUnwrap(PDFDocument(url:url))
        let raw=try XCTUnwrap(doc.string),flat=raw.filter{!$0.isWhitespace}
        XCTAssertTrue(snap.rows.allSatisfy{flat.contains($0.filter{!$0.isWhitespace})})
        for i in 0..<doc.pageCount{XCTAssertTrue(doc.page(at:i)?.string?.contains(owner.uuidString)==true)}
        let a=XCTAttachment(data:try Data(contentsOf:url),uniformTypeIdentifier:"com.adobe.pdf")
        a.name="formal-kanyu-professional-report.pdf";a.lifetime = .keepAlways;add(a)
    }

    @MainActor func testFloorReportUsesActualChartAndExportsPDF() throws{
        let owner=UUID()
        let input=XL22KanyuInput(owner:owner,year:2024,mode:"true_manual",heading:180,correction:nil,latitude:nil,longitude:nil,epoch:nil)
        let result=try XCTUnwrap(XL22KanyuResult.compute(input))
        let mark=XL22FloorMark(id:UUID(),x:0.5,y:0.25,room:"大门",palace:"离")
        let rows=XL22FloorPlanWorkspace.reportRows(result:result,scene:"住宅",hasImage:true,marks:[mark],
            northConfirmed:true,northBearing:0,center:CGPoint(x:0.5,y:0.5))
        XCTAssertTrue(rows.contains("坐向："+result.summary))
        XCTAssertTrue(rows.contains("图上北向（用户确认）：0°"))
        XCTAssertTrue(rows.contains("用户当前标记：1 处；不含原始照片。"))
        XCTAssertTrue(rows.contains{$0.hasPrefix("大门 · 离宫 · ")})
        for palace in FengshuiEngine.displayPalaces{
            let base=try XCTUnwrap(result.chart.base[palace])
            let mountain=try XCTUnwrap(result.chart.mtn[palace])
            let face=try XCTUnwrap(result.chart.face[palace])
            let expected=palace+"宫 · 运 "+String(base)+" 山 "+String(mountain)+" 向 "+String(face)
            XCTAssertTrue(rows.contains{$0.hasPrefix(expected)},palace)
        }
        let url=try XL22ChartPDF.make(owner:owner,title:"户型与场景资料报告",rows:rows)
        defer{try? FileManager.default.removeItem(at:url)}
        let doc=try XCTUnwrap(PDFDocument(url:url))
        XCTAssertGreaterThan(doc.pageCount,0)
        XCTAssertTrue(doc.page(at:0)?.string?.contains(owner.uuidString)==true)
        let attachment=XCTAttachment(data:try Data(contentsOf:url),uniformTypeIdentifier:"com.adobe.pdf")
        attachment.name="formal-kanyu-floorplan-report.pdf";attachment.lifetime = .keepAlways;add(attachment)
    }

    func testFloorOrientationUsesConfirmedNorthAndPixelOffsets(){
        XCTAssertEqual(XL22FloorOrientation.palace(x:0,y:-100,northBearing:0),CompassMath.palace(for:0))
        XCTAssertEqual(XL22FloorOrientation.palace(x:100,y:0,northBearing:0),CompassMath.palace(for:90))
        XCTAssertEqual(XL22FloorOrientation.palace(x:100,y:0,northBearing:90),CompassMath.palace(for:0))
        XCTAssertEqual(XL22FloorOrientation.palace(x:0,y:-100,northBearing:90),CompassMath.palace(for:270))
        XCTAssertEqual(XL22FloorOrientation.palace(x:0,y:0,northBearing:0),"中")
        XCTAssertFalse(XL22FloorOrientationState(northBearing:360,centerX:0.5,centerY:0.5,confirmed:true).valid)
        XCTAssertFalse(XL22FloorOrientationState(northBearing:0,centerX:1.2,centerY:0.5,confirmed:true).valid)
    }
}
