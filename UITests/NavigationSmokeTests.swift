import XCTest

final class NavigationSmokeTests: XCTestCase {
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
            XCTAssertTrue(tab.waitForExistence(timeout: 30), title)
            tab.tap()
            let selected = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "isSelected == true"), object: tab)
            XCTAssertEqual(XCTWaiter().wait(for: [selected], timeout: 10), .completed, title)
            let heading = app.descendants(matching: .any).matching(identifier: "workspace." + workspace).firstMatch
            XCTAssertTrue(heading.waitForExistence(timeout: 10), title)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "tab-" + title
            shot.lifetime = .keepAlways
            add(shot)
        }
        let guide = app.buttons["home.learning"]
        XCTAssertTrue(guide.waitForExistence(timeout: 10))
        for _ in 0..<8 where !guide.isHittable {
            app.swipeUp()
            let hittable = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "isHittable == true"), object: guide)
            _ = XCTWaiter().wait(for: [hittable], timeout: 2)
        }
        let guideHittable = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "isHittable == true"), object: guide)
        XCTAssertEqual(XCTWaiter().wait(for: [guideHittable], timeout: 10), .completed)
        guide.tap()
        XCTAssertTrue(app.navigationBars["白话使用指南"].waitForExistence(timeout: 10))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "learning-guide"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
