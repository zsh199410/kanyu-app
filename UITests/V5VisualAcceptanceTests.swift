import XCTest

/// Actual application screenshots. Fixture files are installed only into a fresh CI
/// simulator's standard sandbox; there is no application seeding flag or alternate UI.
final class V5VisualAcceptanceTests: XCTestCase {
    func testFourThemesOnFixedPersonAndNativeScreens() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        let owner = "00000000-0000-4000-8000-000000005000"
        func screenshot(_ name: String) {
            XCTAssertFalse(app.alerts.firstMatch.exists, "An app alert invalidates the visual evidence")
            XCTAssertFalse(XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch.exists, "A system permission alert invalidates the visual evidence")
            let a = XCTAttachment(screenshot: app.screenshot());a.name = name;a.lifetime = .keepAlways;add(a)
        }
        func frame(_ id: String) -> [String: Double]? {
            let element = app.descendants(matching: .any).matching(identifier: id).firstMatch
            guard element.exists else { return nil }
            let f = element.frame
            return ["x": f.minX, "y": f.minY, "width": f.width, "height": f.height]
        }
        for theme in ["song", "night", "celadon", "collection"] {
            app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", theme,
                "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
            app.launch()
            XCTAssertTrue(app.buttons["locked.home.switch"].waitForExistence(timeout: 10))
            let selected = app.staticTexts["locked.home.owner"]
            XCTAssertTrue(selected.waitForExistence(timeout: 10))
            XCTAssertTrue((selected.value as? String ?? "").contains(owner))
            screenshot("v5-visual-" + theme + "-home")
            let layout: [String: Any] = ["theme": theme, "fixtureOwner": owner,
                "screen": ["width": app.frame.width, "height": app.frame.height],
                "person": frame("workspace.workbench") ?? [:],
                "brand": frame("locked.home") ?? [:],
                "features": v3FeatureBounds(app),
                "baziEntry": frame("locked.home.bazi") ?? [:],
                "surveyEntry": frame("locked.home.fengshui") ?? [:],
                "visualApproval": false, "metricStatus": "Awaiting GPT reviewed bounds; no 98% claim"]
            let receipt = XCTAttachment(data: try JSONSerialization.data(withJSONObject: layout, options: [.prettyPrinted, .sortedKeys]), uniformTypeIdentifier: "public.json")
            receipt.name = "v5-layout-" + theme;receipt.lifetime = .keepAlways;add(receipt)
            for kind in ["bazi", "ziwei", "qimen", "fengshui"] {
                v3SelectTab(app, kind)
                XCTAssertTrue(app.scrollViews["locked." + kind + ".page"].waitForExistence(timeout: 10))
                screenshot("v5-visual-" + theme + "-" + kind)
            }
            v3OpenHomeDestination(app, "locked.home.reports")
            XCTAssertTrue(app.navigationBars["个人命书"].waitForExistence(timeout: 10))
            screenshot("v5-visual-" + theme + "-library")
            v3OpenHomeDestination(app, "locked.home.profiles")
            XCTAssertTrue(app.navigationBars["档案"].waitForExistence(timeout: 10))
            screenshot("v5-visual-" + theme + "-profiles")
            v3ReturnHome(app)
            for kind in ["bazi", "ziwei"] {
                v3SelectTab(app, kind)
                let result = app.staticTexts["locked." + kind + ".result.owner"]
                XCTAssertTrue(result.waitForExistence(timeout: 10));XCTAssertEqual(result.value as? String, owner)
                screenshot("v5-visual-" + theme + "-" + kind + "-owner")
            }
            app.terminate()
        }
    }
}
