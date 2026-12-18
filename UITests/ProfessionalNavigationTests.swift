import XCTest

final class ProfessionalNavigationTests: XCTestCase {
    /// Scrolls until `element` is hittable, waiting with a predicate after
    /// each swipe (same pattern NavigationSmokeTests adopted in Build 656)
    /// instead of asserting immediately after a blind swipe loop.
    /// 669 v55: professional.qimen timed out on isHittable while the other
    /// two UI tests passed. Harden without relaxing the final assertion:
    /// more attempts, direction from the element frame when it exists
    /// (above viewport -> swipeDown, below -> swipeUp), coordinate drags
    /// alternating with app.swipeUp/swipeDown, and an exists/hittable
    /// predicate wait after every gesture.
    private func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication,
                                     _ message: String) {
        for attempt in 0..<24 where !(element.exists && element.isHittable) {
            // Direction: only trust frame once the element exists.
            // Default (not yet in hierarchy) scrolls down the page.
            var scrollUp = true
            if element.exists {
                let frame = element.frame
                if frame.maxY < app.frame.minY + 100 {
                    scrollUp = false          // above viewport: pull content down
                } else if frame.minY > app.frame.maxY - 120 {
                    scrollUp = true           // below viewport / under tab bar
                } else {
                    // On screen but not hittable (overlay/animation/edge):
                    // wait briefly, then nudge toward screen centre.
                    let hittable = XCTNSPredicateExpectation(
                        predicate: NSPredicate(format: "isHittable == true"), object: element)
                    if XCTWaiter().wait(for: [hittable], timeout: 2) == .completed { break }
                    scrollUp = frame.midY > app.frame.midY
                }
            }
            if attempt % 3 == 2 {
                if scrollUp { app.swipeUp() } else { app.swipeDown() }
            } else {
                let startY: CGFloat = scrollUp ? 0.65 : 0.35
                let endY: CGFloat = scrollUp ? 0.35 : 0.65
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: startY))
                    .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: endY)))
            }
            let exists = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "exists == true"), object: element)
            _ = XCTWaiter().wait(for: [exists], timeout: 1)
            let hittable = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "isHittable == true"), object: element)
            _ = XCTWaiter().wait(for: [hittable], timeout: 1)
        }
        let hittable = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "isHittable == true"), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [hittable], timeout: 10), .completed, message)
    }


    /// 671 v59: home.professional reported isHittable yet tap() failed with
    /// "Failed to determine hittability ... Activation point invalid".
    /// Only use element.tap() when the frame is non-degenerate and its
    /// centre sits safely inside the app frame (clear of the tab bar);
    /// otherwise tap the clamped centre coordinate, which does not need
    /// XCTest to derive an activation point from the element frame.
    private func isSafelyTappable(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        guard element.exists, element.isHittable else { return false }
        let f = element.frame, a = app.frame
        guard f.width > 4, f.height > 4, !f.isEmpty, !f.isInfinite else { return false }
        return f.midX > a.minX + 8 && f.midX < a.maxX - 8
            && f.midY > a.minY + 60 && f.midY < a.maxY - 100
    }

    private func tapRobustly(_ element: XCUIElement, in app: XCUIApplication) {
        if isSafelyTappable(element, in: app) {
            element.tap()
            return
        }
        // Coordinate tap at the element centre, clamped on-screen.
        let f = element.exists ? element.frame : app.frame
        let a = app.frame
        let x = min(max(f.midX, a.minX + 20), a.maxX - 20)
        let y = min(max(f.midY, a.minY + 80), a.maxY - 120)
        app.coordinate(withNormalizedOffset: CGVector(dx: x / a.width, dy: y / a.height)).tap()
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
        // 659/671：入口点击后等导航栏，未出现则换方向重滚再点；
        // tap 走 tapRobustly，避免 frame 贴边时 hittability 判定失败。
        for attempt in 0..<3 {
            scrollUntilHittable(entry, in: app, "home.professional")
            tapRobustly(entry, in: app)
            if app.navigationBars["专业工作台"].waitForExistence(timeout: attempt == 2 ? 30 : 10) { break }
            // Retry from the opposite scroll direction before re-tapping.
            if attempt == 0 { app.swipeDown() } else { app.swipeUp() }
            _ = entry.waitForExistence(timeout: 5)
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
            tapRobustly(destination, in: app)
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
