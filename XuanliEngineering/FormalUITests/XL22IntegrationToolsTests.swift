import XCTest

// Additive evidence; existing A/B/C assertions remain unchanged.
final class XL22IntegrationToolsTests:XCTestCase{
    override func setUp(){continueAfterFailure=false}
    private func shot(_ app:XCUIApplication,_ name:String){
        let a=XCTAttachment(screenshot:app.screenshot());a.name=name;a.lifetime = .keepAlways;add(a)
        let tree=XCTAttachment(string:app.debugDescription);tree.name=name+"-tree";tree.lifetime = .keepAlways;add(tree)
    }
    func testHomeToolsRealDestinations() throws {
        let app=XCUIApplication()
        app.launchArguments=["--xl22-ui-test","--xl22-reset"];app.launch()
        let edit=app.buttons["xl22.edit"];XCTAssertTrue(edit.waitForExistence(timeout:15));edit.tap()
        let name=app.textFields["xl22.name"];XCTAssertTrue(name.waitForExistence(timeout:20));name.tap();name.typeText("Audit Integration")
        app.buttons["xl22.create"].tap()
        let clock=app.textFields["xl22.clock"];XCTAssertTrue(clock.waitForExistence(timeout:10));clock.tap();clock.typeText("1990-01-01 12:00")
        app.buttons["xl22.save"].tap()
        XCTAssertTrue(app.staticTexts["xl22.home.pillars"].waitForExistence(timeout:15))
        shot(app,"integration-home")
        for (id,title) in [("xl22.home.overview","命盘总览"),("xl22.home.annual","运势资料"),("xl22.home.interpretation","命理解读")]{
            let item=app.buttons[id];XCTAssertTrue(item.waitForExistence(timeout:10));item.tap()
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout:10))
            shot(app,id)
            app.buttons["关闭"].tap()
        }
        for (key,title) in [("classics","古籍知识库"),("history","历史记录"),("publication","命书与海报"),("models","模型管理"),("observation","手相面相"),("settings","设置")]{
            let item=app.buttons["xl22.home.quick."+key]
            for _ in 0..<7 where !item.isHittable{app.swipeUp()}
            XCTAssertTrue(item.isHittable,key);item.tap()
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout:10),key)
            if key=="observation"{
                let photo=app.descendants(matching:.any)["xl22.observation.import"].firstMatch
                XCTAssertTrue(photo.waitForExistence(timeout:10))
                XCTAssertFalse(photo.isEnabled,"Photo import must require explicit consent")
            }
            shot(app,"integration-tool-"+key)
            app.buttons["关闭"].tap()
        }
    }
}
