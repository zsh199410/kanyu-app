import XCTest

/// Real manual calculation -> exact snapshot -> real PNG/share, without changing selected profile.
final class V3ManualPosterChainUITests: XCTestCase {
    func testTemporaryChartExportsItsOwnPosterAndPreservesProfile() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", "song",
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch(); defer { app.terminate() }
        let fixture = "00000000-0000-4000-8000-000000005000"
        let name = "临时海报" + String(UUID().uuidString.prefix(6))
        func reveal(_ element: XCUIElement) {
            for direction in [true, false] {
                for _ in 0..<16 {
                    if element.exists && element.isHittable { return }
                    let scroll = app.scrollViews.firstMatch
                    XCTAssertTrue(scroll.exists)
                    if direction { scroll.swipeUp() } else { scroll.swipeDown() }
                }
            }
            XCTFail("Unreachable actual control: " + element.identifier)
        }
        func owner(_ id: String) {
            let value = app.staticTexts[id]
            XCTAssertTrue(value.waitForExistence(timeout: 30))
            XCTAssertEqual(value.value as? String, fixture)
        }
        func shot(_ name: String) {
            let a = XCTAttachment(screenshot: app.screenshot())
            a.name = name; a.lifetime = .keepAlways; add(a)
        }
        func back() {
            let b = app.navigationBars.firstMatch.buttons.element(boundBy: 0)
            XCTAssertTrue(b.waitForExistence(timeout: 10) && b.isHittable)
            b.tap()
        }
        owner("locked.home.owner")
        app.buttons["locked.global.tab_bazi"].tap()
        owner("locked.bazi.result.owner")
        let manual = app.buttons["locked.bazi.manual"]
        reveal(manual); manual.tap()
        let field = app.textFields["命主姓名（可留空）"]
        reveal(field); field.tap(); field.typeText(name)
        let calculate = app.buttons["立即排盘"]
        reveal(calculate); calculate.tap()
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 30))
        let pillars = app.staticTexts["locked.manual.result.pillars"]
        XCTAssertTrue(pillars.waitForExistence(timeout: 20))
        let snapshot = pillars.label
        XCTAssertEqual(snapshot.split(separator: " ").count, 4)
        let poster = app.buttons["locked.manual.poster"]
        reveal(poster); poster.tap()
        XCTAssertTrue(app.navigationBars["命盘海报"].waitForExistence(timeout: 30))
        let subject = app.staticTexts["locked.manual.poster.subject"]
        XCTAssertTrue(subject.waitForExistence(timeout: 15))
        XCTAssertTrue(subject.label.contains(name))
        XCTAssertTrue(subject.label.contains("不归入人物档案"))
        XCTAssertEqual(subject.value as? String, snapshot)
        let preview = app.images["临时命盘海报预览"].firstMatch
        let share = app.buttons["分享海报"]
        XCTAssertTrue(share.waitForExistence(timeout: 60) && share.isEnabled)
        XCTAssertTrue(preview.exists)
        shot("manual-chart-song")
        let picker = app.buttons["海报款式"]
        reveal(picker); picker.tap()
        let premium = app.buttons["尊享预测单"]
        XCTAssertTrue(premium.waitForExistence(timeout: 15)); premium.tap()
        XCTAssertTrue(share.waitForExistence(timeout: 60) && share.isEnabled)
        XCTAssertTrue((picker.label + " " + (picker.value as? String ?? "")).contains("尊享预测单"))
        XCTAssertTrue(preview.exists)
        XCTAssertEqual(subject.value as? String, snapshot)
        shot("manual-chart-premium")
        reveal(share); share.tap()
        let activity = app.otherElements["ActivityListView"]
        XCTAssertTrue(app.popovers.firstMatch.waitForExistence(timeout: 15) ||
            app.sheets.firstMatch.waitForExistence(timeout: 3) || activity.exists)
        shot("manual-chart-real-share")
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
        XCTAssertTrue(share.exists && share.isEnabled)
        back()
        XCTAssertEqual(pillars.label, snapshot)
        back()
        owner("locked.bazi.result.owner")
        app.buttons["locked.global.tab_ziwei"].tap()
        owner("locked.ziwei.result.owner")
        app.buttons["locked.global.tab_home"].tap()
        owner("locked.home.owner")
    }
}
