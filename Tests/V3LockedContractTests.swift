import XCTest
@testable import Kanyu

final class V3LockedContractTests: XCTestCase {
    func testAllLockedRouteIdentitiesSurviveResourceLoading() {
        let routes = V3RouteRegistry.routes
        XCTAssertEqual(routes.count, 186)
        XCTAssertEqual(Set(routes.map(\.id)).count, 186)
        XCTAssertEqual(Set(routes.map(\.accessibilityID)).count, 186)
        XCTAssertTrue(routes.allSatisfy { !$0.label.isEmpty && !$0.target.isEmpty && $0.accessibilityID == "locked." + $0.id })
        XCTAssertEqual(Array(routes.prefix(5)).map(\.target), ["home", "bazi", "ziwei", "qimen", "fengshui"])
    }
    @MainActor func testFifthStackAndNativeBackDoNotRewriteOtherPaths() {
        let router = V5Router(tabCount: 5)
        router.open(.profileCenter)
        router.tab = 4
        router.open(.locked("fengshui.plan_import"))
        let fifth = router.path(for: 4)
        fifth.wrappedValue.removeLast()
        XCTAssertEqual(router.stack(for: 0).routes, [.profileCenter])
        XCTAssertTrue(router.stack(for: 4).routes.isEmpty)
        V3RouteRegistry.open("global.tab_qimen", router: router)
        XCTAssertEqual(router.tab, 3)
    }
    func testPromptRejectsMixedProfilesEvenWithIdenticalFacts() throws {
        let owner = UUID(), other = UUID()
        let snapshots = [LockedChartSnapshot(profileID: owner, source: "八字", engineVersion: "709", facts: ["四柱":"甲子"]), .init(profileID: other, source: "紫微", engineVersion: "709", facts: ["四柱":"甲子"])]
        XCTAssertThrowsError(try LockedPromptBuilder.build(profileID: owner, topic: "综合", style: "白话", snapshots: snapshots, allowedKeys: ["四柱"])) { error in
            guard case LockedPromptError.mixedProfiles = error else { return XCTFail("Wrong rejection: \(error)") }
        }
    }
    func testPromptDropsIdentityAndUnknownFieldsAtSerializationBoundary() throws {
        let id = UUID()
        let snapshot = LockedChartSnapshot(profileID: id, source: "八字", engineVersion: "709", facts: ["四柱":"甲子 乙丑 丙寅 丁卯", "姓名":"不可泄露姓名", "address":"不可泄露地址", "birthDate":"不可泄露生辰", "unknown":"不可泄露其他字段"])
        let text = try LockedPromptBuilder.build(profileID: id, topic: "事业", style: "专业", snapshots: [snapshot], allowedKeys: ["四柱", "姓名", "address"])
        XCTAssertTrue(text.contains("甲子 乙丑 丙寅 丁卯"))
        for secret in [id.uuidString, "不可泄露", "birthDate", "unknown"] { XCTAssertFalse(text.contains(secret), secret) }
    }
    func testEmptyComputedDataCannotProduceFakePrompt() {
        let id = UUID()
        XCTAssertThrowsError(try LockedPromptBuilder.build(profileID: id, topic: "综合", style: "白话", snapshots: [], allowedKeys: []))
        XCTAssertThrowsError(try LockedPromptBuilder.build(profileID: id, topic: "综合", style: "白话", snapshots: [.init(profileID: id, source: "八字", engineVersion: "709", facts: ["姓名":"隐藏"])], allowedKeys: ["姓名"]))
    }
    func testFloorplanRoundTripRetainsStableOwnerAndManualAnnotations() throws {
        let id = UUID()
        var plan = V3Floorplan(ownerID: id)
        plan.orientation = 271; plan.centerX = 0.37; plan.centerY = 0.64; plan.checked = ["清理通道"]
        let decoded = try JSONDecoder().decode(V3Floorplan.self, from: JSONEncoder().encode(plan))
        XCTAssertEqual(decoded.ownerID, id)
        XCTAssertEqual(decoded.orientation, 271)
        XCTAssertEqual(decoded.centerX, 0.37)
        XCTAssertEqual(decoded.checked, ["清理通道"])
    }
}
