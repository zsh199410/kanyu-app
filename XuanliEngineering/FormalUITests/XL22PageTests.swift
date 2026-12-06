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
        let receipt = app.staticTexts["xl22.bazi.receipt"]
        let receiptFound = receipt.waitForExistence(timeout:10)
        // Keep the original StaticText assertion and timeout. Capture failure evidence before it aborts.
        let tree = app.debugDescription
        let attachment = XCTAttachment(string:tree)
        attachment.name = "A-bazi-accessibility-tree"; attachment.lifetime = .keepAlways; add(attachment)
        let owner = app.descendants(matching:.any).matching(identifier:"xl22.owner").firstMatch
        let anyReceipt = app.descendants(matching:.any).matching(identifier:"xl22.bazi.receipt").firstMatch
        let homeTile = app.buttons["xl22.tile.bazi"]
        let pillars = app.descendants(matching:.any).matching(identifier:"xl22.bazi.pillars").firstMatch
        print("XL27_DIAG staticReceipt=\(receiptFound) anyReceipt=\(anyReceipt.exists) homeTile=\(homeTile.exists) baziPillars=\(pillars.exists) ownerElement=\(owner.exists) ownerLabel=\(owner.exists ? owner.label : "<absent>")")
        if !receiptFound { shot(app,"A-bazi-failure") }
        XCTAssertTrue(receiptFound)
        shot(app,"A-bazi")
        // Additive coverage: original full-chart receipt remains required.
        let plain=app.buttons["白话版"]
        XCTAssertTrue(plain.waitForExistence(timeout:10))
        plain.tap()
        XCTAssertTrue(app.staticTexts["xl22.bazi.plain.pillars"].waitForExistence(timeout:10))
        shot(app,"A-bazi-plain")
        let professional=app.buttons["专业版"]
        XCTAssertTrue(professional.waitForExistence(timeout:10))
        professional.tap()
        XCTAssertTrue(app.staticTexts["xl22.bazi.professional"].waitForExistence(timeout:10))
        shot(app,"A-bazi-professional")
        let complete=app.buttons["完整命局"]
        XCTAssertTrue(complete.waitForExistence(timeout:10))
        complete.tap()
        XCTAssertTrue(receipt.waitForExistence(timeout:10))
        shot(app,"A-bazi-complete")
        let analysis=app.buttons["xl22.bazi.section.analysis"]
        XCTAssertTrue(analysis.waitForExistence(timeout:10))
        if !analysis.isHittable { app.swipeDown() }
        XCTAssertTrue(analysis.isHittable);analysis.tap()
        let strength=app.staticTexts["xl22.bazi.legacy.strength"]
        for _ in 0..<8 where !strength.isHittable {app.swipeUp()}
        XCTAssertTrue(strength.isHittable)
        XCTAssertTrue(["偏强","偏弱","中和"].contains{strength.label.contains($0)})
        shot(app,"A-bazi-analysis")

    }
}
