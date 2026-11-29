import XCTest

/// Locked five-entry UI; frozen historical four-entry tests remain unchanged.
final class V3LockedNavigationUITests: XCTestCase {
    func testFiveNativePagesAndActualOwner() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch(); defer { app.terminate() }
        for key in ["home", "bazi", "ziwei", "qimen", "fengshui"] {
            let tab = app.buttons["locked.global.tab_" + key]
            XCTAssertTrue(tab.waitForExistence(timeout: 10), key)
            XCTAssertTrue(tab.isHittable, key)
            tab.tap()
            let page = app.descendants(matching: .any)["locked." + key + (key == "home" ? "" : ".page")]
            XCTAssertTrue(page.waitForExistence(timeout: 10), key)
            if key == "bazi" || key == "ziwei" {
                let owner = app.staticTexts["locked.chart.owner"]
                XCTAssertTrue(owner.waitForExistence(timeout: 10))
                XCTAssertEqual(owner.value as? String, "00000000-0000-4000-8000-000000005000")
            }
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = "v3-locked-" + key + "-standard-fixture5000"
            screenshot.lifetime = .keepAlways; add(screenshot)
        }
    }
}
