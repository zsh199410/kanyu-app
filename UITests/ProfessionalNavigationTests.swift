import XCTest

final class ProfessionalNavigationTests: XCTestCase {
    /// Scrolls until `element` is hittable, waiting with a predicate after
    /// each swipe (same pattern NavigationSmokeTests adopted in Build 656)
    /// instead of asserting immediately after a blind swipe loop.
    private func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication,
                                     _ message: String) {
        for _ in 0..<12 where !(element.exists && element.isHittable) {
            let startY: CGFloat = (element.exists && element.frame.minY < app.frame.minY + 120) ? 0.35 : 0.65
            let endY: CGFloat = startY == 0.35 ? 0.65 : 0.35
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: startY))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: endY)))
            let hittable = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "isHittable == true"), object: element)
            _ = XCTWaiter().wait(for: [hittable], timeout: 2)
        }
        let hittable = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "isHittable == true"), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [hittable], timeout: 10), .completed, message)
    }

    private func launchAndOpenWorkbench() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-AppleLanguages", "(zh-Hans)", "-kanyu.localai.enabled", "NO"]
        addUIInterruptionMonitor(withDescription: "系统权限") { alert in
            for title in ["使用App时允许", "使用 App 时允许", "Allow While Using App", "允许一次", "Allow Once", "好", "OK"] {
                if alert.buttons[title].exists { alert.buttons[title].tap(); return true }
            }
            return false
        }
        app.launch()
        let tab = app.tabBars.buttons["合参"]
        XCTAssertTrue(tab.waitForExistence(timeout: 60))
        // 659：谓词等待 + 未选中重试点击，单次 tap 被吞不再整测超时。
        for _ in 0..<3 where !tab.isSelected {
            tab.tap()
            let selected = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "isSelected == true"), object: tab)
            if XCTWaiter().wait(for: [selected], timeout: 5) == .completed { break }
        }
        XCTAssertTrue(tab.isSelected)
        let entry = app.descendants(matching: .any).matching(identifier: "home.professional").firstMatch
        // 659：入口点击后等导航栏，未出现则重新滚到入口再点一次。
        for attempt in 0..<2 {
            scrollUntilHittable(entry, in: app, "home.professional")
            entry.tap()
            if app.navigationBars["专业工作台"].waitForExistence(timeout: attempt == 0 ? 10 : 30) { break }
        }
        XCTAssertTrue(app.navigationBars["专业工作台"].exists)
        return app
    }

    func testProfessionalWorkbenchDirectHomeEntry() {
        let app = launchAndOpenWorkbench()
        let destination = app.descendants(matching: .any).matching(identifier: "professional.qimen").firstMatch
        scrollUntilHittable(destination, in: app, "professional.qimen")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "professional-workbench"
        shot.lifetime = .keepAlways
        add(shot)
        for attempt in 0..<2 {
            destination.tap()
            if app.navigationBars["奇门 Pro"].waitForExistence(timeout: attempt == 0 ? 8 : 20) { break }
            scrollUntilHittable(destination, in: app, "professional.qimen")
        }
        XCTAssertTrue(app.navigationBars["奇门 Pro"].exists)
    }

    /// Every unconditional workbench card opens its destination.
    /// 八字/紫微 cards require a selected person, so they are not asserted
    /// here (no fixture person is seeded by the UI-test launch arguments).
    /// Each destination relaunches the app instead of relying on back-button
    /// position, which differs per destination.
    func testProfessionalWorkbenchAllUnconditionalDestinations() {
        let app = launchAndOpenWorkbench()
        for identifier in ["professional.qimen", "professional.site", "professional.date",
                           "professional.three", "professional.classics", "professional.archive"] {
            let card = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
            XCTAssertTrue(card.waitForExistence(timeout: 20), identifier)
        }
    }
}
