import XCTest
final class SettingsUITests:XCTestCase {
    func testOfflineUpdatePlaceholder() {
        let app=XCUIApplication();app.launch()
        XCTAssertTrue(app.navigationBars["设置"].waitForExistence(timeout:10))
        let button=app.buttons["xl29.settings.update"]
        if !button.isHittable {app.swipeUp()}
        XCTAssertTrue(button.waitForExistence(timeout:5));button.tap()
        XCTAssertTrue(app.alerts["更新服务尚未配置"].waitForExistence(timeout:5))
        app.alerts.buttons["确定"].tap()
        XCTAssertTrue(button.exists)
    }
}
