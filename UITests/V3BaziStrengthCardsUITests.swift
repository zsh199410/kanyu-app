import XCTest

/// Native evidence of actual content rather than the presence of route labels.
final class V3BaziStrengthCardsUITests: XCTestCase {
    private let themes = ["song", "night", "celadon", "collection"]
    private let fixture = "00000000-0000-4000-8000-000000005000"
    private enum Missing: Error { case checkpoint(String) }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }
    private func visible(_ item: XCUIElement, in scroll: XCUIElement) -> Bool {
        item.exists && !item.frame.isEmpty && scroll.frame.insetBy(dx: 1, dy: 8).contains(item.frame)
    }
    private func seek(_ item: XCUIElement, scroll: XCUIElement, name: String, app: XCUIApplication) throws {
        for i in 0...30 {
            if visible(item, in: scroll) {
                capture(app, name)
                return
            }
            if i < 30 {
                let a = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.77))
                let b = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.34))
                a.press(forDuration: 0.05, thenDragTo: b)
            }
        }
        XCTFail("Visible checkpoint not found: \(name)")
        throw Missing.checkpoint(name)
    }
    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    func testNativeStrengthReadingActionsAndScrollableDayunInFourThemes() throws {
        continueAfterFailure = false
        for theme in themes {
            let app = XCUIApplication()
            app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", theme,
                "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
            app.launch()
            defer { app.terminate() }
            let tab = app.buttons["locked.global.tab_bazi"]
            XCTAssertTrue(tab.waitForExistence(timeout: 20) && tab.isHittable, theme)
            tab.tap()
            let scroll = app.scrollViews["locked.bazi.page"]
            XCTAssertTrue(scroll.waitForExistence(timeout: 20))
            let owner = app.staticTexts["locked.bazi.result.owner"]
            XCTAssertTrue(owner.waitForExistence(timeout: 35))
            XCTAssertEqual(owner.value as? String, fixture)
            let heading = app.staticTexts["locked.bazi.strength.card.heading"]
            try seek(heading, scroll: scroll, name: "\(theme)-strength-heading", app: app)
            let day = app.staticTexts["locked.bazi.strength.card.daymaster"]
            let level = app.staticTexts["locked.bazi.strength.card.level"]
            let direction = app.staticTexts["locked.bazi.strength.card.direction"]
            XCTAssertTrue(day.exists && level.exists && direction.exists)
            XCTAssertTrue(day.label.hasPrefix("日主 ") && day.label.count > 3)
            XCTAssertTrue(["偏强", "偏弱", "中和"].contains { level.label.contains($0) })
            XCTAssertTrue(direction.label.hasPrefix("喜用方向 ") && direction.label.count > 5)
            let expected = [day.label, level.label, direction.label]
            try seek(direction, scroll: scroll, name: "\(theme)-strength-values", app: app)
            try seek(app.staticTexts["locked.bazi.core.card.heading"], scroll: scroll,
                     name: "\(theme)-reading", app: app)
            let core = app.staticTexts["locked.bazi.core.card.item.0"]
            XCTAssertTrue(core.exists && !core.label.isEmpty)
            try seek(core, scroll: scroll, name: "\(theme)-reading-content", app: app)

            let dayun = app.scrollViews["locked.bazi.dayun.scroll"]
            try seek(dayun, scroll: scroll, name: "\(theme)-dayun-start", app: app)
            let decades = (0..<20).map { element(app, "locked.bazi.decade.\($0)") }.filter { $0.exists }
            XCTAssertGreaterThan(decades.count, 5, "Fixture must expose later decades")
            guard let last = decades.last, let yearText = last.value as? String,
                  let year = Int(yearText) else {
                XCTFail("Missing real terminal decade year"); throw Missing.checkpoint("dayun")
            }
            XCTAssertGreaterThanOrEqual(year, 2058)
            for _ in 0..<15 {
                if visible(last, in: dayun) { break }
                dayun.swipeLeft()
            }
            XCTAssertTrue(visible(last, in: dayun), "\(theme): terminal \(year) decade must be reachable")
            capture(app, "\(theme)-dayun-latest-\(year)")

            try seek(app.staticTexts["locked.bazi.actions.card.heading"], scroll: scroll,
                     name: "\(theme)-actions-heading", app: app)
            for id in ["bazi.balance", "bazi.environment", "bazi.career", "bazi.relationship"] {
                let reference = app.staticTexts["locked.bazi.actions.reference." + id]
                try seek(reference, scroll: scroll, name: "\(theme)-actions-\(id)", app: app)
                XCTAssertFalse(reference.label.isEmpty)
            }
            let disclosure = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label == %@", "全部功能与交互入口")).firstMatch
            try seek(disclosure, scroll: scroll, name: "\(theme)-details-entry", app: app)
            disclosure.tap()
            let strength = element(app, "locked.bazi.strength")
            try seek(strength, scroll: scroll, name: "\(theme)-strength-entry", app: app)
            strength.tap()
            let detail = app.staticTexts["locked.bazi.card.detail.heading"]
            XCTAssertTrue(detail.waitForExistence(timeout: 20))
            XCTAssertEqual(detail.label, "日主强弱")
            for (index, value) in zip([0, 1, 3], expected) {
                XCTAssertEqual(app.staticTexts["locked.bazi.card.detail.line.\(index)"].label, value)
            }
            capture(app, "\(theme)-strength-shared-detail")
            XCTAssertFalse(app.alerts.firstMatch.exists)
            app.terminate()
        }
    }
}
