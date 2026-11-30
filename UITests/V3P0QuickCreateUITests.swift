import XCTest

final class V3P0QuickCreateUITests: XCTestCase {
    func testFixedCreateAfterScrollAndCancelPreservesOwner() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", "song",
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        defer { app.terminate() }
        let owner = app.staticTexts["locked.home.owner"]
        XCTAssertTrue(owner.waitForExistence(timeout: 15))
        let expected = "00000000-0000-4000-8000-000000005000"
        XCTAssertEqual(owner.value as? String, expected)
        let scroll = app.scrollViews.firstMatch
        XCTAssertTrue(scroll.exists)
        scroll.swipeUp()
        let create = app.buttons["locked.home.create"]
        XCTAssertTrue(create.exists && create.isHittable)
        create.tap()
        XCTAssertTrue(app.navigationBars["新建人物"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.textFields["person.form.name"].exists)
        XCTAssertFalse(app.buttons["person.form.save"].isEnabled)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "v3-create-after-scroll"; shot.lifetime = .keepAlways; add(shot)
        app.buttons["person.form.cancel"].tap()
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        scroll.swipeDown()
        XCTAssertTrue(owner.waitForExistence(timeout: 10))
        XCTAssertEqual(owner.value as? String, expected)
    }
}
