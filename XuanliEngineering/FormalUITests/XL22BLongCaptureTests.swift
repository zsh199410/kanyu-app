import XCTest
import Foundation

// Additional evidence-only test. XL22BPageTests and every existing assertion
// remain byte-for-byte unchanged.
final class XL22BLongCaptureTests:XCTestCase {
    override func setUp(){continueAfterFailure=false}
    func testB3FullPageEvidence() throws {
        let app=XCUIApplication()
        app.launchArguments=["--xl22-ui-test","--xl22-reset"]
        app.launch()
        let edit=app.buttons["xl22.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout:15));edit.tap()
        let name=app.textFields["xl22.name"]
        XCTAssertTrue(name.waitForExistence(timeout:20));name.tap();name.typeText("Audit B")
        app.buttons["xl22.create"].tap()
        let clock=app.textFields["xl22.clock"]
        XCTAssertTrue(clock.waitForExistence(timeout:10));clock.tap();clock.typeText("1990-01-01 12:00")
        app.buttons["xl22.save"].tap()
        XCTAssertTrue(app.staticTexts["xl22.home.pillars"].waitForExistence(timeout:15))
        app.buttons["紫微"].tap()
        XCTAssertTrue(app.staticTexts["xl22.ziwei.receipt"].waitForExistence(timeout:15))
        // First run Qimen so the combined tab can show all three genuine charts.
        app.buttons["奇门"].tap()
        let calculate=app.buttons["xl22.qimen.calculate"]
        XCTAssertTrue(calculate.waitForExistence(timeout:10))
        for _ in 0..<4 where !calculate.isHittable {app.swipeUp()}
        calculate.tap()
        XCTAssertTrue(app.staticTexts["xl22.qimen.receipt"].waitForExistence(timeout:15))
        try top(app,page:"qimen",anchor:"xl22.qimen.clock.label",type:.staticText)
        try capture(app,page:"qimen",key:"qimen")
        app.buttons["紫微"].tap()
        for key in ["chart","analysis","year","combined"] {
            try top(app,page:"ziwei",anchor:"xl22.ziwei.section."+key,type:.button)
            app.buttons["xl22.ziwei.section."+key].tap()
            try capture(app,page:"ziwei",key:key)
        }
        try top(app,page:"ziwei",anchor:"xl22.ziwei.section.chart",type:.button)
        app.buttons["xl22.ziwei.section.chart"].tap()
        for key in ["decadal","annual","monthly"] {
            try top(app,page:"ziwei",anchor:"xl22.ziwei.period."+key,type:.button)
            app.buttons["xl22.ziwei.period."+key].tap()
            try capture(app,page:"ziwei",key:key)
        }
    }
    private func viewport(_ app:XCUIApplication,page:String)throws->CGRect {
        let scroll=app.scrollViews["xl22."+page+".scroll"]
        XCTAssertTrue(scroll.waitForExistence(timeout:10))
        let nav=app.buttons["奇门"].frame
        let frame=scroll.frame.intersection(app.frame)
        let bottom=min(frame.maxY,nav.minY-3)
        let rect=CGRect(x:frame.minX,y:frame.minY,width:frame.width,height:bottom-frame.minY)
        XCTAssertGreaterThan(rect.height,200)
        return rect
    }
    private func move(_ app:XCUIApplication,page:String,up:Bool,shortStep:Bool=false)throws {
        let rect=try viewport(app,page:page)
        let origin=app.coordinate(withNormalizedOffset:.zero)
        // Left edge of the scroll viewport, outside the interactive wheel.
        let x=rect.minX+5-app.frame.minX
        let start=rect.minY+rect.height*(up ? (shortStep ? 0.68:0.75):0.22)-app.frame.minY
        let end=rect.minY+rect.height*(up ? (shortStep ? 0.36:0.22):0.75)-app.frame.minY
        origin.withOffset(CGVector(dx:x,dy:start)).press(forDuration:0.08,
            thenDragTo:origin.withOffset(CGVector(dx:x,dy:end)),
            withVelocity:.slow,thenHoldForDuration:0.18)
        Thread.sleep(forTimeInterval:0.55)
    }
    private func top(_ app:XCUIApplication,page:String,anchor:String,type:XCUIElement.ElementType)throws {
        let element=app.descendants(matching:type)[anchor]
        for _ in 0..<24 {
            let rect=try viewport(app,page:page)
            if element.exists && rect.contains(element.frame) && element.isHittable {
                // An extra short return toward the start keeps header and chart in frame.
                try move(app,page:page,up:false)
                return
            }
            try move(app,page:page,up:false)
        }
        XCTFail("B3 top anchor not reached: "+anchor)
    }
    private func attach(_ text:String,name:String) {
        let a=XCTAttachment(string:text);a.name=name;a.lifetime = .keepAlways;add(a)
    }
    private func capture(_ app:XCUIApplication,page:String,key:String)throws {
        Thread.sleep(forTimeInterval:0.6)
        let end=app.staticTexts["xl22."+page+".end"]
        var rows=[[String:Any]]()
        var reached=false
        for index in 0..<24 {
            let frame=try viewport(app,page:page)
            let full=app.frame
            let a=XCTAttachment(screenshot:app.screenshot())
            a.name="B3-"+key+"-tile-"+String(format:"%02d",index);a.lifetime = .keepAlways;add(a)
            attach(app.debugDescription,name:"B3-"+key+"-tree-"+String(format:"%02d",index))
            let visible=end.exists && frame.contains(end.frame)
            rows.append(["index":index,"viewport":[frame.minX-full.minX,frame.minY-full.minY,frame.width,frame.height],
                         "screen":[full.width,full.height],"end_visible":visible])
            if visible {reached=true;break}
            // Analysis cards need greater real overlap; preserve the original stitch gate.
            try move(app,page:page,up:true,shortStep:key=="analysis")
        }
        let metadata:[String:Any]=["key":key,"page":page,"tiles":rows,"reached_bottom":reached]
        let data=try JSONSerialization.data(withJSONObject:metadata,options:[.sortedKeys])
        attach(String(decoding:data,as:UTF8.self),name:"B3-"+key+"-meta")
        XCTAssertTrue(reached,"B3 scroll coverage incomplete for "+key)
    }
}
