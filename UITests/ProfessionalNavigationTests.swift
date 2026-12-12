import XCTest

final class ProfessionalNavigationTests: XCTestCase {
    func testProfessionalWorkbenchDirectHomeEntry() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-AppleLanguages", "(zh-Hans)", "-kanyu.localai.enabled", "NO"]
        app.launch()
        let tab = app.tabBars.buttons["合参"]
        XCTAssertTrue(tab.waitForExistence(timeout: 30))
        tab.tap()
        let entry = app.descendants(matching: .any).matching(identifier: "home.professional").firstMatch
        for _ in 0..<12 {
            if entry.exists && entry.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(entry.exists && entry.isHittable)
        entry.tap()
        XCTAssertTrue(app.navigationBars["专业工作台"].waitForExistence(timeout: 15))
        let destination = app.descendants(matching: .any).matching(identifier: "professional.qimen").firstMatch
        for _ in 0..<8 {
            if destination.exists && destination.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(destination.exists && destination.isHittable)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "professional-workbench"
        shot.lifetime = .keepAlways
        add(shot)
        destination.tap()
        XCTAssertTrue(app.navigationBars["奇门 Pro"].waitForExistence(timeout: 15))
    }
}
