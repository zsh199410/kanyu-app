import XCTest

final class NavigationSmokeTests: XCTestCase {
    /// 659 稳定性：谓词等待 + 未选中时重试点击，避免单次 tap 被动画/抖动吞掉后整测超时。
    private func tapTabUntilSelected(_ tab: XCUIElement, _ title: String) {
        XCTAssertTrue(tab.waitForExistence(timeout: 30), title)
        for _ in 0..<3 {
            if tab.isSelected { break }
            tab.tap()
            let selected = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "isSelected == true"), object: tab)
            if XCTWaiter().wait(for: [selected], timeout: 5) == .completed { break }
        }
        XCTAssertTrue(tab.isSelected, title)
    }

    func testCoreTabsAndLearningGuide() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-AppleLanguages", "(zh-Hans)"]
        addUIInterruptionMonitor(withDescription: "系统权限") { alert in
            for title in ["使用App时允许", "使用 App 时允许", "Allow While Using App", "允许一次", "Allow Once", "好", "OK"] {
                if alert.buttons[title].exists { alert.buttons[title].tap(); return true }
            }
            return false
        }
        app.launch()
        let workspaces = [("合参", "workbench"), ("八字", "bazi"), ("紫微", "ziwei"),
                          ("奇门", "qimen"), ("堪舆", "survey"), ("合参", "workbench")]
        for (title, workspace) in workspaces {
            let tab = app.tabBars.buttons[title]
            tapTabUntilSelected(tab, title)
            let heading = app.descendants(matching: .any).matching(identifier: "workspace." + workspace).firstMatch
            XCTAssertTrue(heading.waitForExistence(timeout: 20), title)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "tab-" + title
            shot.lifetime = .keepAlways
            add(shot)
        }
        let guide = app.buttons["home.learning"]
        XCTAssertTrue(guide.waitForExistence(timeout: 20))
        // 659：小幅拖拽代替整屏 swipeUp，避免过冲把入口甩出可视区。
        for _ in 0..<12 where !(guide.exists && guide.isHittable) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65))
                .press(forDuration: 0.05,
                       thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            let hittable = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "isHittable == true"), object: guide)
            _ = XCTWaiter().wait(for: [hittable], timeout: 2)
        }
        let guideHittable = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "isHittable == true"), object: guide)
        XCTAssertEqual(XCTWaiter().wait(for: [guideHittable], timeout: 10), .completed)
        // 659：点击后谓词等导航栏，未出现则重试一次（tap 可能被滚动惯性吞掉）。
        for attempt in 0..<2 {
            guide.tap()
            if app.navigationBars["白话使用指南"].waitForExistence(timeout: attempt == 0 ? 8 : 20) { break }
            XCTAssertTrue(guide.waitForExistence(timeout: 10))
        }
        XCTAssertTrue(app.navigationBars["白话使用指南"].exists)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "learning-guide"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
