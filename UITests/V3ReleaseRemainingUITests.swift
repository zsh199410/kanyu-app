import XCTest

/// Remaining old business assertions through real V3 navigation.
/// No launch-shell overrides, test-specific product controls or fake results.
final class V3ReleaseRemainingUITests: XCTestCase {
    private let fixture = "00000000-0000-4000-8000-000000005000"
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", "song",
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        return app
    }
    private func reveal(_ element: XCUIElement, _ app: XCUIApplication) {
        for upward in [true, false] {
            for _ in 0..<20 {
                if element.exists && element.isHittable { return }
                if upward { app.scrollViews.firstMatch.swipeUp() }
                else { app.scrollViews.firstMatch.swipeDown() }
            }
        }
        XCTFail("Unreachable real control: " + element.identifier)
    }
    private func owner(_ app: XCUIApplication, _ id: String) {
        let value = app.staticTexts[id]
        XCTAssertTrue(value.waitForExistence(timeout: 20))
        XCTAssertEqual(value.value as? String, fixture)
    }
    private func back(_ app: XCUIApplication) {
        let button = app.navigationBars.firstMatch.buttons.element(boundBy: 0)
        XCTAssertTrue(button.waitForExistence(timeout: 10) && button.isHittable)
        button.tap()
    }
    private func shot(_ app: XCUIApplication, _ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name; a.lifetime = .keepAlways; add(a)
    }
    func testManualBaziCalculationPreservesSelectedProfile() {
        continueAfterFailure = false
        let app = launch(); defer { app.terminate() }
        owner(app, "locked.home.owner")
        app.buttons["locked.global.tab_bazi"].tap()
        owner(app, "locked.bazi.result.owner")
        let entry = app.buttons["locked.bazi.manual"]
        reveal(entry, app); entry.tap()
        let field = app.textFields["命主姓名（可留空）"]
        reveal(field, app); field.tap()
        let name = "QA临时排盘" + String(UUID().uuidString.prefix(6))
        field.typeText(name)
        let calculate = app.buttons["立即排盘"]
        reveal(calculate, app); calculate.tap()
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 20))
        let receipt = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "四柱：年柱")).firstMatch
        reveal(receipt, app)
        XCTAssertTrue(receipt.label.contains("月柱") && receipt.label.contains("日柱") && receipt.label.contains("时柱"))
        shot(app, "v3-manual-calculated-result")
        back(app)
        owner(app, "locked.bazi.result.owner")
        app.buttons["locked.global.tab_home"].tap()
        owner(app, "locked.home.owner")
    }
    func testDirectGeneratedPDFSharingReturnsToPublicationAndOwner() {
        continueAfterFailure = false
        let app = launch(); defer { app.terminate() }
        owner(app, "locked.home.owner")
        let reports = app.buttons["locked.home.reports"]
        reveal(reports, app); reports.tap()
        owner(app, "locked.reports.owner")
        let generateEntry = app.buttons["locked.reports.generate"]
        reveal(generateEntry, app); generateEntry.tap()
        let generate = app.buttons["生成命书文件"]
        reveal(generate, app); generate.tap()
        let share = app.buttons["分享命书文件"]
        XCTAssertTrue(share.waitForExistence(timeout: 60))
        reveal(share, app)
        share.tap()
        let activity = app.otherElements["ActivityListView"]
        XCTAssertTrue(app.popovers.firstMatch.waitForExistence(timeout: 15) ||
            app.sheets.firstMatch.waitForExistence(timeout: 3) || activity.exists)
        shot(app, "v3-direct-real-publication-share")
        let close = app.buttons["header.closeButton"]
        if close.waitForExistence(timeout: 5) && close.isHittable { close.tap() }
        else if app.buttons["取消"].exists { app.buttons["取消"].tap() }
        else if app.otherElements["PopoverDismissRegion"].firstMatch.exists {
            app.otherElements["PopoverDismissRegion"].firstMatch.tap()
        } else if app.popovers.firstMatch.exists { app.popovers.firstMatch.swipeDown() }
        else if app.sheets.firstMatch.exists { app.sheets.firstMatch.swipeDown() }
        XCTAssertTrue(app.popovers.firstMatch.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 10))
        XCTAssertTrue(activity.waitForNonExistence(timeout: 10))
        XCTAssertTrue(share.exists && share.isHittable, "Must restore the actual generated publication")
        back(app)
        owner(app, "locked.reports.owner")
        back(app)
        owner(app, "locked.home.owner")
    }
}
