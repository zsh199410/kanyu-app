import XCTest
final class XL22BPageTests:XCTestCase{
    override func setUp(){continueAfterFailure=false}
    func testBZiweiAndQimen(){
        let app=XCUIApplication();app.launchArguments=["--xl22-ui-test","--xl22-reset"];app.launch()
        let edit=app.buttons["xl22.edit"];XCTAssertTrue(edit.waitForExistence(timeout:15));edit.tap()
        let name=app.textFields["xl22.name"];XCTAssertTrue(name.waitForExistence(timeout:20));name.tap();name.typeText("Audit B");app.buttons["xl22.create"].tap()
        let clock=app.textFields["xl22.clock"];XCTAssertTrue(clock.waitForExistence(timeout:10));clock.tap();clock.typeText("1990-01-01 12:00");app.buttons["xl22.save"].tap()
        XCTAssertTrue(app.staticTexts["xl22.home.pillars"].waitForExistence(timeout:15))
        app.buttons["紫微"].tap()
        XCTAssertTrue(app.staticTexts["xl22.ziwei.receipt"].waitForExistence(timeout:15));shot(app,"B-ziwei")
        app.buttons["xl22.ziwei.section.analysis"].tap()
        let ziweiWorkbench=app.buttons["xl22.ziwei.workbench"].firstMatch
        for _ in 0..<20 where !ziweiWorkbench.isHittable{app.swipeUp()}
        XCTAssertTrue(ziweiWorkbench.isHittable);ziweiWorkbench.tap()
        shot(app,"B-ziwei-expanded")
        XCTAssertEqual(ziweiWorkbench.value as? String,"已展开","展开按钮必须进入真实展开状态")
        let ziweiReceipt=app.staticTexts["xl22.ziwei.workbench.receipt"]
        for _ in 0..<8 where !ziweiReceipt.isHittable{app.swipeUp()}
        shot(app,"B-ziwei-workbench");XCTAssertTrue(ziweiReceipt.exists)
        app.buttons["奇门"].tap()
        let run=app.buttons["xl22.qimen.calculate"];XCTAssertTrue(run.waitForExistence(timeout:10));if !run.isHittable{app.swipeUp()};run.tap()
        let receipt=app.staticTexts["xl22.qimen.receipt"];XCTAssertTrue(receipt.waitForExistence(timeout:15));if !receipt.isHittable{app.swipeUp()};shot(app,"B-qimen")
        let qimenWorkbench=app.buttons["xl22.qimen.workbench"].firstMatch
        for _ in 0..<15 where !qimenWorkbench.isHittable{app.swipeUp()}
        XCTAssertTrue(qimenWorkbench.isHittable);qimenWorkbench.tap()
        shot(app,"B-qimen-expanded")
        XCTAssertEqual(qimenWorkbench.value as? String,"已展开","展开按钮必须进入真实展开状态")
        let qimenReceipt=app.staticTexts["xl22.qimen.workbench.receipt"]
        for _ in 0..<8 where !qimenReceipt.isHittable{app.swipeUp()}
        shot(app,"B-qimen-workbench");XCTAssertTrue(qimenReceipt.exists)
    }
    private func shot(_ app:XCUIApplication,_ name:String){let a=XCTAttachment(screenshot:app.screenshot());a.name=name;a.lifetime = .keepAlways;add(a);let tree=XCTAttachment(string:app.debugDescription);tree.name=name+"-tree";tree.lifetime = .keepAlways;add(tree)}
}
