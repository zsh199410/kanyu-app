import XCTest
final class XL22PageTests:XCTestCase{
    override func setUp(){continueAfterFailure=false}
    private func shot(_ app:XCUIApplication,_ name:String){
        let a=XCTAttachment(screenshot:app.screenshot());a.name=name;a.lifetime = .keepAlways;add(a)
    }
    func testAHomeAndBaziRealInput(){
        let app=XCUIApplication();app.launchArguments=["--xl22-ui-test","--xl22-reset"];app.launch()
        let edit=app.buttons["xl22.edit"];XCTAssertTrue(edit.waitForExistence(timeout:15));edit.tap()
        let name=app.textFields["xl22.name"];XCTAssertTrue(name.waitForExistence(timeout:20));name.tap();name.typeText("Audit A")
        app.buttons["xl22.create"].tap()
        let clock=app.textFields["xl22.clock"];XCTAssertTrue(clock.waitForExistence(timeout:10));clock.tap();clock.typeText("1990-01-01 12:00")
        app.buttons["xl22.save"].tap()
        XCTAssertTrue(app.staticTexts["xl22.home.pillars"].waitForExistence(timeout:15))
        shot(app,"A-home")
        app.buttons["xl22.tile.bazi"].tap()
        XCTAssertTrue(app.staticTexts["xl22.bazi.receipt"].waitForExistence(timeout:10))
        shot(app,"A-bazi")
    }
}
