import XCTest

/// Additive native evidence only. Never treats an entry label as a completed
/// interpretation or a screenshot as human visual approval.
final class V3LowerScrollEvidenceUITests: XCTestCase {
    private let themes = ["song", "night", "celadon", "collection"]
    private let fixture = "00000000-0000-4000-8000-000000005000"

    private enum EvidenceError: Error { case missing(String) }

    private func launch(_ theme: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", theme,
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
        app.launch()
        return app
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func visible(_ element: XCUIElement, in scroll: XCUIElement) -> Bool {
        guard element.exists else { return false }
        let frame = element.frame
        let viewport = scroll.frame.insetBy(dx: 2, dy: 12)
        return !frame.isEmpty && viewport.contains(frame)
    }

    private func visibleLabel(_ label: String, app: XCUIApplication, scroll: XCUIElement) -> Bool {
        let query = NSPredicate(format: "label == %@", label)
        return (app.staticTexts.matching(query).allElementsBoundByIndex +
            app.buttons.matching(query).allElementsBoundByIndex).contains { visible($0, in: scroll) }
    }

    private func swipe(_ scroll: XCUIElement) {
        let start = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.50, dy: 0.78))
        let end = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.50, dy: 0.31))
        start.press(forDuration: 0.05, thenDragTo: end)
    }

    private func seek(_ name: String, app: XCUIApplication, scroll: XCUIElement,
                      theme: String, limit: Int = 18, condition: () -> Bool) throws {
        for index in 0...limit {
            if condition() {
                capture(app, "\(theme)-\(name)")
                return
            }
            if index < limit {
                swipe(scroll)
                capture(app, "\(theme)-\(name)-scroll-\(String(format: "%02d", index + 1))")
            }
        }
        XCTFail("\(theme): requested visible checkpoint missing: \(name)")
        throw EvidenceError.missing(name)
    }

    private func open(_ page: String, app: XCUIApplication) throws -> XCUIElement {
        let tab = app.buttons["locked.global.tab_" + page]
        guard tab.waitForExistence(timeout: 20), tab.isHittable else {
            XCTFail("Missing native tab \(page)"); throw EvidenceError.missing(page)
        }
        tab.tap()
        let scroll = app.scrollViews["locked." + page + ".page"]
        guard scroll.waitForExistence(timeout: 20) else {
            XCTFail("Missing native scroll \(page)"); throw EvidenceError.missing(page)
        }
        return scroll
    }

    func testBaziLowerScrollEvidenceInFourThemes() throws {
        continueAfterFailure = false
        for theme in themes {
            let app = launch(theme)
            defer { app.terminate() }
            let scroll = try open("bazi", app: app)
            let owner = app.staticTexts["locked.bazi.result.owner"]
            XCTAssertTrue(owner.waitForExistence(timeout: 30), theme)
            XCTAssertEqual(owner.value as? String, fixture, theme)
            capture(app, "\(theme)-bazi-00-start")
            swipe(scroll)
            capture(app, "\(theme)-bazi-01-first-scroll")
            try seek("bazi-02-ten-gods", app: app, scroll: scroll, theme: theme) {
                self.visibleLabel("十神关系", app: app, scroll: scroll)
            }
            try seek("bazi-03-strength-analysis-link", app: app, scroll: scroll, theme: theme) {
                self.visibleLabel("查看原有专业格局、强弱与用神分析", app: app, scroll: scroll)
            }
            try seek("bazi-04-dayun", app: app, scroll: scroll, theme: theme) {
                self.visibleLabel("大运流年", app: app, scroll: scroll) &&
                    self.visible(app.descendants(matching: .any)["locked.bazi.decade.0"].firstMatch, in: scroll)
            }
            try seek("bazi-05-reading-entry", app: app, scroll: scroll, theme: theme) {
                self.visible(app.buttons["locked.bazi.full"].firstMatch, in: scroll)
            }
            let disclosure = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label == %@", "全部功能与交互入口"))
            try seek("bazi-06-feature-disclosure", app: app, scroll: scroll, theme: theme) {
                disclosure.allElementsBoundByIndex.contains { self.visible($0, in: scroll) && $0.isHittable }
            }
            guard let header = disclosure.allElementsBoundByIndex.first(where: {
                self.visible($0, in: scroll) && $0.isHittable
            }) else { throw EvidenceError.missing("bazi feature disclosure") }
            header.tap()
            try seek("bazi-07-strength-entry", app: app, scroll: scroll, theme: theme) {
                self.visible(app.buttons["locked.bazi.strength"].firstMatch, in: scroll)
            }
            try seek("bazi-08-improvement-entry", app: app, scroll: scroll, theme: theme) {
                self.visible(app.buttons["locked.bazi.improvement"].firstMatch, in: scroll)
            }
            XCTAssertFalse(app.alerts.firstMatch.exists, theme)
            app.terminate()
        }
    }

    func testQimenLowerRowEvidenceInFourThemes() throws {
        continueAfterFailure = false
        for theme in themes {
            let app = launch(theme)
            defer { app.terminate() }
            let scroll = try open("qimen", app: app)
            let first = app.buttons["locked.qimen.cell.5"]
            XCTAssertTrue(first.waitForExistence(timeout: 30), theme)
            capture(app, "\(theme)-qimen-00-start")
            try seek("qimen-01-lower-row-8-1-6", app: app, scroll: scroll, theme: theme) {
                [8, 1, 6].allSatisfy {
                    self.visible(app.buttons["locked.qimen.cell.\($0)"], in: scroll)
                }
            }
            XCTAssertFalse(app.alerts.firstMatch.exists, theme)
            app.terminate()
        }
    }
}
