import XCTest
final class XL22CPageTests:XCTestCase{
    override func setUp(){continueAfterFailure=false}
    func testCManualKanyuAndRestore(){
        let app=XCUIApplication();app.launchArguments=["--xl22-ui-test","--xl22-reset"];app.launch()
        let edit=app.buttons["xl22.edit"];XCTAssertTrue(edit.waitForExistence(timeout:15));edit.tap()
        let name=app.textFields["xl22.name"];XCTAssertTrue(name.waitForExistence(timeout:20));name.tap();name.typeText("Audit C");app.buttons["xl22.create"].tap()
        let clock=app.textFields["xl22.clock"];XCTAssertTrue(clock.waitForExistence(timeout:10));clock.tap();clock.typeText("1990-01-01 12:00");app.buttons["xl22.save"].tap()
        XCTAssertTrue(app.staticTexts["xl22.home.pillars"].waitForExistence(timeout:15))
        app.buttons["堪舆"].tap()
        let y=app.textFields["xl22.kanyu.year"];XCTAssertTrue(y.waitForExistence(timeout:10));y.tap();y.typeText("2024")
        let d=app.textFields["xl22.kanyu.bearing"];d.tap();d.typeText("180")
        let calc=app.buttons["xl22.kanyu.calculate"];if !calc.isHittable{app.swipeUp()};calc.tap()
        let receipt=app.staticTexts["xl22.kanyu.receipt"];XCTAssertTrue(receipt.waitForExistence(timeout:15));XCTAssertTrue(receipt.label.contains("午山子向"));if !receipt.isHittable{app.swipeUp()}
        let a=XCTAttachment(screenshot:app.screenshot());a.name="C-kanyu";a.lifetime = .keepAlways;add(a)
        let workspace=app.buttons["xl22.kanyu.floorplan"].firstMatch
        for _ in 0..<18 where !workspace.isHittable{app.swipeUp()}
        XCTAssertTrue(workspace.isHittable);workspace.tap()
        let expandedTree=XCTAttachment(string:app.debugDescription);expandedTree.name="C-kanyu-expanded-tree";expandedTree.lifetime = .keepAlways;add(expandedTree)
        XCTAssertEqual(workspace.value as? String,"已展开","展开按钮必须进入真实展开状态")
        let scene=app.staticTexts["xl22.kanyu.scene.receipt"]
        for _ in 0..<8 where !scene.isHittable{app.swipeUp()}
        let tree=XCTAttachment(string:app.debugDescription);tree.name="C-kanyu-workspace-tree";tree.lifetime = .keepAlways;add(tree)
        let actual=XCTAttachment(screenshot:app.screenshot());actual.name="C-kanyu-workspace-before-assert";actual.lifetime = .keepAlways;add(actual)
        XCTAssertTrue(scene.exists);XCTAssertTrue(scene.label.contains("午山子向"))
        let floorplan=app.descendants(matching:.any)["xl22.kanyu.floorplan.import"].firstMatch
        XCTAssertTrue(floorplan.exists)
        let evidence=XCTAttachment(screenshot:app.screenshot());evidence.name="C-kanyu-workspace";evidence.lifetime = .keepAlways;add(evidence)
        app.terminate();app.launchArguments=["--xl22-ui-test"];app.launch()
        XCTAssertTrue(app.staticTexts["xl22.kanyu.receipt"].waitForExistence(timeout:15))
        app.buttons["首页"].tap();XCTAssertTrue(app.staticTexts["xl22.home.pillars"].waitForExistence(timeout:10))
        app.buttons["八字"].tap();XCTAssertTrue(app.staticTexts["xl22.bazi.receipt"].waitForExistence(timeout:10))
        app.buttons["紫微"].tap();XCTAssertTrue(app.staticTexts["xl22.ziwei.receipt"].waitForExistence(timeout:10))
        app.buttons["奇门"].tap();XCTAssertTrue(app.buttons["xl22.qimen.calculate"].waitForExistence(timeout:10))
        app.buttons["堪舆"].tap();XCTAssertTrue(app.staticTexts["xl22.kanyu.receipt"].waitForExistence(timeout:10))
    }
}
