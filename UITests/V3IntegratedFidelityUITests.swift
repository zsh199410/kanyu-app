import XCTest

/// Native screenshots for all five screens in each of the four actual themes.
/// This creates review evidence; it deliberately makes no claim of visual approval.
final class V3IntegratedFidelityUITests: XCTestCase {
    func testFiveNativeScreensInFourThemes() throws {
        continueAfterFailure = false
        let fixture = "00000000-0000-4000-8000-000000005000"
        for theme in ["song", "night", "celadon", "collection"] {
            let app = XCUIApplication()
            app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", theme,
                "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
            app.launch()
            defer { app.terminate() }
            let owner = app.staticTexts["locked.home.owner"]
            XCTAssertTrue(owner.waitForExistence(timeout: 20))
            XCTAssertEqual(owner.value as? String, fixture)
            for key in ["home", "bazi", "ziwei", "qimen", "fengshui"] {
                let tab = app.buttons["locked.global.tab_" + key]
                XCTAssertTrue(tab.waitForExistence(timeout: 15) && tab.isHittable, key)
                tab.tap()
                let id = key == "home" ? "home.scroll" : "locked." + key + ".page"
                let scroll = app.scrollViews[id]
                XCTAssertTrue(scroll.waitForExistence(timeout: 20), id)
                let frame = scroll.frame
                XCTAssertTrue(frame.width.isFinite && frame.height.isFinite && frame.minX.isFinite && frame.minY.isFinite, id)
                XCTAssertGreaterThan(frame.width, 0, id)
                XCTAssertGreaterThan(frame.height, 0, id)
                if key == "bazi" || key == "ziwei" {
                    let chartOwner = app.staticTexts["locked." + key + ".result.owner"]
                    XCTAssertTrue(chartOwner.waitForExistence(timeout: 30), key)
                    XCTAssertEqual(chartOwner.value as? String, fixture)
                }
                if key == "ziwei" {
                    XCTAssertTrue(app.descendants(matching: .any)["locked.ziwei.center_art"].waitForExistence(timeout: 15))
                }
                if key == "qimen" {
                    XCTAssertTrue(app.buttons["locked.qimen.cell.1"].waitForExistence(timeout: 20))
                }
                XCTAssertFalse(app.alerts.firstMatch.exists)
                let screenshot = XCTAttachment(screenshot: app.screenshot())
                screenshot.name = "integrated-native-" + theme + "-" + key
                screenshot.lifetime = .keepAlways
                add(screenshot)
            }
            app.terminate()
        }
    }
}
