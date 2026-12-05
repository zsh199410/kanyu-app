import XCTest
@testable import XuanliEngineering
final class XL22FormalATests:XCTestCase{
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
}
