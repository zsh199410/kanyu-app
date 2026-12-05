import XCTest
@testable import XuanliEngineering
final class XL22FormalCTests:XCTestCase{
    @MainActor func testFivePageOwnerAndNavigationRestore()async throws{
        let url=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:url)}
        let store=XLDataStore(root:url),prefs=UserDefaults(suiteName:UUID().uuidString)!
        let a=try await store.createProfile(name:"A"),b=try await store.createProfile(name:"B")
        let d=XL22Model.parseClock("1990-01-01 12:00")!
        try await store.saveBirth(XL22Birth(owner:a.id,clock:d,gender:"M",longitude:nil),owner:a.id)
        try await store.saveQimen(XL22QimenInput(owner:a.id,clock:d,longitude:nil,method:"chaibu",jigong:"kun2",angan:true),owner:a.id)
        let row=XL22KanyuInput(owner:a.id,year:2024,mode:"true_manual",heading:180,correction:nil,latitude:nil,longitude:nil,epoch:nil)
        let vm=XL22Model(store:store,preferences:prefs)
        await vm.restore();await vm.select(a.id)
        let ok=await vm.saveKanyu(row);XCTAssertTrue(ok)
        XCTAssertEqual(vm.kanyu?.sitMountain,"午");XCTAssertEqual(vm.kanyu?.faceMountain,"子")
        XCTAssertEqual(vm.kanyu?.chart.base,FengshuiEngine.chart(period:9,sitMountain:"午",sitPalace:"离",faceMountain:"子",facePalace:"坎").base)
        for page in XL14Page.allCases{vm.setPage(page);XCTAssertEqual(vm.page,page)}
        await vm.select(b.id);XCTAssertNil(vm.birth);XCTAssertNil(vm.bazi);XCTAssertNil(vm.ziwei);XCTAssertNil(vm.qimen);XCTAssertNil(vm.kanyu)
        await vm.select(a.id)
        let fresh=XL22Model(store:store,preferences:prefs);await fresh.restore()
        XCTAssertEqual(fresh.owner,a.id);XCTAssertEqual(fresh.page,.fengshui);XCTAssertNotNil(fresh.bazi);XCTAssertNotNil(fresh.ziwei);XCTAssertNotNil(fresh.qimen);XCTAssertEqual(fresh.kanyuInput,row)
        do{try await store.saveKanyu(row,owner:b.id);XCTFail("wrong owner accepted")}catch{}
    }
    func testActualCompassResolver(){
        let id=UUID()
        let row=XL22KanyuInput(owner:id,year:2024,mode:"magnetic_manual",heading:358,correction:5,latitude:nil,longitude:nil,epoch:nil)
        XCTAssertEqual(XL22KanyuResult.compute(row)?.trueNorth,3)
        let wmm=XL22KanyuInput(owner:id,year:2024,mode:"magnetic_wmm",heading:90,correction:nil,latitude:30.654,longitude:107.77,epoch:2026)
        XCTAssertEqual(XL22KanyuResult.compute(wmm)?.trueNorth,CompassBearingResolver.resolve(manual:nil,magnetic:90,deviceTrue:-1,latitude:30.654,longitude:107.77,year:2026)?.trueNorth)
    }
}
