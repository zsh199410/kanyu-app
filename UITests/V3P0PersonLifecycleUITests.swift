import XCTest

/// Create and remove only test-owned profiles through native public UI.
final class V3P0PersonLifecycleUITests: XCTestCase {
    func testSameNameRealChartOwnerAndPersistence() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", "song", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch(); defer { app.terminate() }
        let fixture = "00000000-0000-4000-8000-000000005000"
        let name = "归属回归" + String(UUID().uuidString.prefix(6))
        func reveal(_ element: XCUIElement) {
            for _ in 0..<12 {
                if element.exists && element.isHittable { return }
                app.scrollViews.firstMatch.swipeUp()
            }
            for _ in 0..<12 {
                if element.exists && element.isHittable { return }
                app.scrollViews.firstMatch.swipeDown()
            }
            XCTFail("Unreachable control: " + element.identifier)
        }
        func tab(_ key: String) {
            let button = app.buttons["locked.global.tab_" + key]
            XCTAssertTrue(button.waitForExistence(timeout: 10)); button.tap()
        }
        func profiles() {
            tab("home")
            let entry = app.buttons["locked.home.profiles"]
            reveal(entry); entry.tap()
            XCTAssertTrue(app.buttons["v5.profile.create"].waitForExistence(timeout: 10))
        }
        func create() {
            let button = app.buttons["v5.profile.create"]
            reveal(button); button.tap()
            let field = app.textFields["person.form.name"]
            XCTAssertTrue(field.waitForExistence(timeout: 10))
            field.tap(); field.typeText(name)
            app.buttons["person.form.save"].tap()
            XCTAssertTrue(button.waitForExistence(timeout: 10))
        }
        func assertCharts(_ id: String) {
            for key in ["bazi", "ziwei"] {
                tab(key)
                let result = app.staticTexts["locked." + key + ".result.owner"]
                XCTAssertTrue(result.waitForExistence(timeout: 20), "Real result did not load: " + key)
                XCTAssertEqual(result.value as? String, id)
            }
        }
        profiles()
        create()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap(); search.typeText(name + "\n")
        let identities = app.staticTexts.matching(identifier: "v5.profile.uuid")
        XCTAssertTrue(identities.firstMatch.waitForExistence(timeout: 10))
        let first = try XCTUnwrap(identities.firstMatch.value as? String)
        XCTAssertNotEqual(first, fixture)
        create()
        var secondID: String?
        for _ in 0..<12 {
            secondID = identities.allElementsBoundByIndex.compactMap { $0.value as? String }.first { $0 != first }
            if secondID != nil { break }
            app.scrollViews.firstMatch.swipeUp()
        }
        let second = try XCTUnwrap(secondID)
        XCTAssertNotEqual(first, second); XCTAssertNotEqual(second, fixture)
        for id in [second, first] {
            let select = app.buttons["v5.profile.select." + id]
            reveal(select); if select.isEnabled { select.tap() }
            assertCharts(id)
            tab("home")
        }
        app.terminate(); app.launch()
        assertCharts(first)
        profiles()
        let restore = app.buttons["v5.profile.select." + fixture]
        reveal(restore); if restore.isEnabled { restore.tap() }
        for id in [first, second] {
            let manage = app.buttons["v5.profile.manage." + id]
            reveal(manage); manage.tap()
            app.buttons["删除档案与归属记录"].tap()
            app.alerts["删除人物档案？"].buttons["确认删除"].tap()
            XCTAssertTrue(manage.waitForNonExistence(timeout: 10))
        }
        assertCharts(fixture)
    }
}
