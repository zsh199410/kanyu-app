import XCTest

/// Independent V5 contract. Original five-tab UI suites stay frozen and are not
/// silently adapted or treated as successful on this incompatible navigation.
final class V5NavigationUITests: XCTestCase {
    func testFourPrimaryEntriesAndThemeSurviveRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        let entries = [("home", "locked.home"), ("bazi", "locked.bazi.page"), ("ziwei", "locked.ziwei.page"),
                       ("qimen", "locked.qimen.page"), ("fengshui", "locked.fengshui.page")]
        for (title, identity) in entries {
            let tab = app.buttons["locked.global.tab_" + title]
            XCTAssertTrue(tab.waitForExistence(timeout: 15), title)
            tab.tap()
            XCTAssertTrue(tab.isSelected, "Native rail selection did not attach: \(title)")
            XCTAssertTrue(app.descendants(matching: .any).matching(identifier: identity).firstMatch.waitForExistence(timeout: 10), identity)
        }
        v3OpenHomeDestination(app, "locked.home.reports")
        XCTAssertTrue(app.navigationBars["个人命书"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["locked.reports.owner"].waitForExistence(timeout: 10))
        v3OpenHomeDestination(app, "locked.home.profiles")
        XCTAssertTrue(app.navigationBars["档案"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["v5.profile.create"].waitForExistence(timeout: 10))
        v3ReturnHome(app)
        func appearance() {
            let menu = app.buttons["全局设置与功能"]
            XCTAssertTrue(menu.waitForExistence(timeout: 10))
            menu.tap()
            app.buttons["外观"].tap()
            XCTAssertTrue(app.navigationBars["四时外观"].waitForExistence(timeout: 10))
        }
        appearance()
        let night = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "玄夜星河 Pro")).firstMatch
        XCTAssertTrue(night.waitForExistence(timeout: 10))
        night.tap()
        XCTAssertTrue(app.navigationBars["四时外观"].exists, "Theme selection reset the current route")
        XCTAssertTrue(night.isSelected)
        app.terminate()
        app.launch()
        appearance()
        XCTAssertTrue(app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "玄夜星河 Pro")).firstMatch.isSelected)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "v5-night-theme-persistence-simulator"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
