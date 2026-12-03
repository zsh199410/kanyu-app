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
            // A horizontal HStack has no vertical 8pt gutter or trailing 1pt
            // gutter. The generic vertical seek inset can reject a fully
            // displayed terminal tile even at the true right content edge.
            // Test against the real clipped viewport, with only 1pt rounding
            // tolerance, and require the real terminal button to be hittable.
            func dayunViewport() -> CGRect {
                dayun.frame.intersection(scroll.frame).intersection(app.frame)
            }
            func terminalVisible() -> Bool {
                guard last.exists else { return false }
                let viewport = dayunViewport()
                let frame = last.frame
                guard !viewport.isNull, !viewport.isEmpty,
                      !frame.isNull, !frame.isEmpty else { return false }
                return viewport.insetBy(dx: -1, dy: -1).contains(frame)
                    && viewport.contains(CGPoint(x: frame.midX, y: frame.midY))
                    && last.isHittable
            }

            // Use actual on-screen horizontal drags instead of an element
            // swipe which can invoke AX scroll-to-visible on a nested scroller.
            // Keep the original finite 15-gesture budget and terminal-year gate.
            var trace: [String] = ["theme=\(theme) terminalYear=\(year)"]
            for attempt in 0..<15 {
                let viewport = dayunViewport()
                trace.append("attempt=\(attempt) viewport=\(viewport) terminal=\(last.frame) visible=\(terminalVisible())")
                if terminalVisible() { break }
                guard !viewport.isNull, viewport.width > 40, viewport.height > 12 else {
                    XCTFail("\(theme): horizontal viewport not on screen: \(viewport)")
                    throw Missing.checkpoint("dayun-viewport")
                }
                let origin = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
                let start = origin.withOffset(CGVector(
                    dx: viewport.minX - app.frame.minX + viewport.width * 0.84,
                    dy: viewport.midY - app.frame.minY))
                let end = origin.withOffset(CGVector(
                    dx: viewport.minX - app.frame.minX + viewport.width * 0.16,
                    dy: viewport.midY - app.frame.minY))
                start.press(forDuration: 0.05, thenDragTo: end)
                capture(app, "\(theme)-dayun-drag-\(attempt+1)")
            }
            let reached = terminalVisible()
            trace.append("final viewport=\(dayunViewport()) terminal=\(last.frame) visible=\(reached)")
            let receipt = XCTAttachment(string: trace.joined(separator: "\n"))
            receipt.name = "\(theme)-dayun-reachability-\(year)"
            receipt.lifetime = .keepAlways
            add(receipt)
            XCTAssertTrue(reached, "\(theme): terminal \(year) decade must be fully visible and hittable; \(trace.last ?? "")")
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
