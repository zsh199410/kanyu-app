import XCTest

final class V3P0ThemeUITests: XCTestCase {
    func testFourThemesFiveNativePages() {
        continueAfterFailure = false
        let app = XCUIApplication()
        for theme in ["song", "night", "celadon", "collection"] {
            app.launchArguments = ["-onboardingDone", "YES", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN", "-v5.theme", theme]
            app.launch()
            for key in ["home", "bazi", "ziwei", "qimen", "fengshui"] {
                let tab = app.buttons["locked.global.tab_" + key]
                XCTAssertTrue(tab.waitForExistence(timeout: 15), theme + ":" + key)
                tab.tap()
                let page = app.descendants(matching: .any)["locked." + key + (key == "home" ? "" : ".page")]
                XCTAssertTrue(page.waitForExistence(timeout: 15))
                if key == "bazi" || key == "ziwei" {
                    let owner = app.staticTexts["locked.chart.owner"]
                    XCTAssertTrue(owner.waitForExistence(timeout: 10))
                    XCTAssertEqual(owner.value as? String, "00000000-0000-4000-8000-000000005000")
                }
                let attachment = XCTAttachment(screenshot: app.screenshot())
                attachment.name = "v3-" + theme + "-" + key
                attachment.lifetime = .keepAlways
                add(attachment)
            }
            app.terminate()
        }
    }
}
