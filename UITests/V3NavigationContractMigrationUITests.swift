import XCTest

/// Default V3 production shell only. No alternate shell or synthetic controls.
final class V3NavigationContractMigrationUITests: XCTestCase {
    func testVisibleFiveEntrancesAndRealPickerUUIDAcrossChartsAndRelaunch() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", "song",
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        defer { app.terminate() }
        let fixture = "00000000-0000-4000-8000-000000005000"
        let name = "迁移验收" + String(UUID().uuidString.prefix(6))
        func reveal(_ element: XCUIElement) {
            for direction in [true, false] {
                for _ in 0..<16 {
                    if element.exists && element.isHittable { return }
                    let scroll = app.scrollViews.firstMatch
                    XCTAssertTrue(scroll.exists)
                    if direction { scroll.swipeUp() } else { scroll.swipeDown() }
                }
            }
            XCTFail("Unreachable real control: " + element.identifier)
        }
        func tab(_ key: String) {
            let button = app.buttons["locked.global.tab_" + key]
            XCTAssertTrue(button.waitForExistence(timeout: 15) && button.isHittable, key)
            button.tap()
            XCTAssertTrue(button.isSelected, key)
        }
        func owner(_ id: String, _ expected: String) {
            let element = app.staticTexts[id]
            XCTAssertTrue(element.waitForExistence(timeout: 30), id)
            let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: element)
            XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 30), .completed, id)
            XCTAssertEqual(element.value as? String, expected, id)
        }
        func charts(_ id: String) {
            for key in ["bazi", "ziwei"] {
                tab(key)
                owner("locked." + key + ".result.owner", id)
            }
            tab("home")
            owner("locked.home.owner", id)
        }
        for key in ["home", "bazi", "ziwei", "qimen", "fengshui"] {
            tab(key)
            let page = app.descendants(matching: .any)["locked." + key + (key == "home" ? "" : ".page")]
            XCTAssertTrue(page.waitForExistence(timeout: 15), key)
        }
        tab("home")
        owner("locked.home.owner", fixture)
        let profiles = app.buttons["locked.home.profiles"]
        reveal(profiles); profiles.tap()
        let create = app.buttons["v5.profile.create"]
        reveal(create); create.tap()
        let field = app.textFields["person.form.name"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap(); field.typeText(name)
        app.buttons["person.form.save"].tap()
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap(); search.typeText(name + "\n")
        let uuid = app.staticTexts.matching(identifier: "v5.profile.uuid").firstMatch
        XCTAssertTrue(uuid.waitForExistence(timeout: 10))
        let second = try XCTUnwrap(uuid.value as? String)
        XCTAssertNotEqual(second, fixture)
        v3ReturnHome(app)
        owner("locked.home.owner", fixture)
        let picker = app.buttons["locked.home.switch"]
        XCTAssertTrue(picker.waitForExistence(timeout: 10))
        for id in [second, fixture, second] {
            reveal(picker); picker.tap()
            XCTAssertTrue(app.navigationBars["切换命主"].waitForExistence(timeout: 10))
            let choice = app.buttons["v5.person.choice." + id]
            reveal(choice); choice.tap()
            owner("locked.home.owner", id)
            charts(id)
        }
        app.terminate(); app.launch()
        owner("locked.home.owner", second)
        charts(second)
        reveal(picker); picker.tap()
        let original = app.buttons["v5.person.choice." + fixture]
        reveal(original); original.tap()
        owner("locked.home.owner", fixture)
        reveal(profiles); profiles.tap()
        let manage = app.buttons["v5.profile.manage." + second]
        reveal(manage); manage.tap()
        app.buttons["删除档案与归属记录"].tap()
        app.alerts["删除人物档案？"].buttons["确认删除"].tap()
        XCTAssertTrue(manage.waitForNonExistence(timeout: 10))
        let evidence = XCTAttachment(screenshot: app.screenshot())
        evidence.name = "v3-contract-real-picker-cleanup"; evidence.lifetime = .keepAlways; add(evidence)
    }
}
