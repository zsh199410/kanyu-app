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
        XCTAssertTrue(tab.waitForExistence(timeout: 30))
        tab.tap()
        let selected = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "isSelected == true"), object: tab)
        XCTAssertEqual(XCTWaiter().wait(for: [selected], timeout: 10), .completed)
        let entry = app.descendants(matching: .any).matching(identifier: "home.professional").firstMatch
        scrollUntilHittable(entry, in: app, "home.professional")
        entry.tap()
        XCTAssertTrue(app.navigationBars["专业工作台"].waitForExistence(timeout: 15))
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
        destination.tap()
        XCTAssertTrue(app.navigationBars["奇门 Pro"].waitForExistence(timeout: 15))
    }

    /// Every unconditional workbench card opens its destination.
    /// 八字/紫微 cards require a selected person, so they are not asserted
    /// here (no fixture person is seeded by the UI-test launch arguments).
    /// Each destination relaunches the app instead of relying on back-button
    /// position, which differs per destination.
    func testProfessionalWorkbenchAllUnconditionalDestinations() {
        let destinations = [
            ("professional.qimen", "奇门 Pro"),
            ("professional.site", "堪舆 Pro"),
            ("professional.date", "择吉 Pro"),
            ("professional.three", "三术联合工作台"),
            ("professional.classics", "古籍智库"),
            ("professional.archive", "资料报告归档"),
        ]
        for (identifier, navigationTitle) in destinations {
            let app = launchAndOpenWorkbench()
            let card = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
            scrollUntilHittable(card, in: app, identifier)
            card.tap()
            XCTAssertTrue(app.navigationBars[navigationTitle].waitForExistence(timeout: 15),
                          identifier)
            app.terminate()
        }
    }
}
