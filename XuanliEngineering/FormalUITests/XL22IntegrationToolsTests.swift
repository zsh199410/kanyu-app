import XCTest

// Additive evidence; existing A/B/C assertions remain unchanged.
final class XL22IntegrationToolsTests:XCTestCase{
    override func setUp(){continueAfterFailure=false}
    private func shot(_ app:XCUIApplication,_ name:String){
        let a=XCTAttachment(screenshot:app.screenshot());a.name=name;a.lifetime = .keepAlways;add(a)
        let tree=XCTAttachment(string:app.debugDescription);tree.name=name+"-tree";tree.lifetime = .keepAlways;add(tree)
    }
    // Exercise the home-only accessible header without assuming the optional
    // sunrise asset has been approved and installed yet.
    func testHomeHeaderAccessibilityType() throws {
        let app=XCUIApplication()
        app.launchArguments=["--xl22-ui-test","--xl22-reset",
                             "-UIPreferredContentSizeCategoryName","UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let edit=app.buttons["xl22.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout:15))
        let header=app.descendants(matching:.any).matching(NSPredicate(format:"label CONTAINS %@ AND label CONTAINS %@","玄理阁","八字 · 紫微 · 奇门 · 堪舆")).firstMatch
        XCTAssertTrue(header.waitForExistence(timeout:10),"Native title and subtitle must remain exposed")
        // Capture the initial accessibility viewport before any assertion can abort.
        shot(app,"integration-home-accessibility-header-initial")
        let scroll=pageScroll(app)
        XCTAssertTrue(scroll.exists,"Expected a visible vertical page scroll view, not the horizontal bottom navigation")
        let frames=app.scrollViews.allElementsBoundByIndex.map{String(describing:$0.frame)}.joined(separator:"; ")
        let diagnostic="header=\(header.frame); pageScroll=\(scroll.frame); allScrolls=\(frames)"
        print("XL_HOME_ACCESSIBILITY_VIEWPORT "+diagnostic)
        XCTAssertTrue(visibleEndpoint(app,header),"Large-text home heading must fit within the scroll viewport: "+diagnostic)
        XCTAssertTrue(bringIntoView(app,edit,up:true,max:12),"Profile editor must remain reachable")
        shot(app,"integration-home-accessibility-header")
        edit.tap()
        XCTAssertTrue(app.textFields["xl22.name"].waitForExistence(timeout:15))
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
        // The decorative 78pt medallion overlaps the inner corners of the
        // four entrance cards. Tap inside that shared visual region, not
        // merely at each accessibility element's center.
        for (id,title,right,bottom) in [
            ("xl22.tile.bazi","",true,true),
            ("xl22.home.overview","命盘总览",false,true),
            ("xl22.home.annual","运势资料",true,false),
            ("xl22.home.interpretation","命理解读",false,false)
        ] {
            let item=app.buttons[id]
            XCTAssertTrue(item.waitForExistence(timeout:10),id)
            XCTAssertTrue(item.isHittable,id)
            let frame=item.frame
            XCTAssertGreaterThan(frame.width,44,id)
            XCTAssertGreaterThan(frame.height,44,id)
            XCTAssertTrue(visibleEndpoint(app,item),"Entrance must be fully visible: "+id)
            let x:CGFloat=right ? 1-12/frame.width : 12/frame.width
            let y:CGFloat=bottom ? 1-12/frame.height : 12/frame.height
            item.coordinate(withNormalizedOffset:CGVector(dx:x,dy:y)).tap()
            if id == "xl22.tile.bazi" {
                XCTAssertTrue(app.staticTexts["xl22.bazi.receipt"].waitForExistence(timeout:15),id)
                app.buttons["首页"].tap()
                XCTAssertTrue(app.staticTexts["xl22.home.pillars"].waitForExistence(timeout:15))
            } else {
                XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout:10),id)
                app.buttons["关闭"].tap()
            }
        }
        shot(app,"integration-home-medallion-hit-regression")
        for (key,title) in [("classics","古籍知识库"),("history","历史记录"),("publication","命书与海报"),("models","模型管理"),("observation","手相面相"),("settings","设置")]{
            let item=app.buttons["xl22.home.quick."+key]
            for _ in 0..<7 where !item.isHittable{app.swipeUp()}
            XCTAssertTrue(item.isHittable,key);item.tap()
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout:10),key)
            if key=="models"{
                XCTAssertTrue(app.staticTexts["xl33.model.name"].waitForExistence(timeout:10))
                XCTAssertTrue(app.staticTexts["xl33.model.status"].label.contains("无需等待微调"))
                XCTAssertFalse(app.buttons["选择专项模型并运行真实推理"].exists)
            }
            if key=="observation"{
                let photo=app.descendants(matching:.any)["xl22.observation.import"].firstMatch
                XCTAssertTrue(photo.waitForExistence(timeout:10))
                XCTAssertFalse(photo.isEnabled,"Photo import must require explicit consent")
                let camera=app.buttons["xl22.observation.camera"]
                XCTAssertTrue(camera.waitForExistence(timeout:10))
                XCTAssertFalse(camera.isEnabled,"Camera must require explicit consent")
                let consent=app.switches["xl22.observation.consent"]
                XCTAssertTrue(consent.waitForExistence(timeout:10))
                consent.tap()
                XCTAssertTrue(photo.isEnabled)
                XCTAssertTrue(camera.isEnabled)
                consent.tap()
                XCTAssertFalse(photo.isEnabled)
                XCTAssertFalse(camera.isEnabled)
            }
            shot(app,"integration-tool-"+key)
            app.buttons["关闭"].tap()
        }
    }

    // Additional visual evidence from actual rendered simulator viewports.
    // Do not stitch images or claim coverage when the expected end was not reached.
    private func pageScroll(_ app:XCUIApplication)->XCUIElement {
        // Accessibility Dynamic Type introduces a horizontal ScrollView in
        // XL14Shell's bottom navigation. XCTest enumeration is not page order.
        // Choose the largest on-screen vertical viewport; nested horizontal
        // controls and off-screen tab content are not the page scroll view.
        let screen=app.frame
        let vertical=app.scrollViews.allElementsBoundByIndex.filter { scroll in
            let frame=scroll.frame
            let visible=frame.intersection(screen)
            return !visible.isNull && !visible.isEmpty && frame.height>frame.width
                && visible.height>visible.width
        }
        return vertical.max { lhs,rhs in
            let a=lhs.frame.intersection(screen)
            let b=rhs.frame.intersection(screen)
            return a.width*a.height < b.width*b.height
        } ?? app.scrollViews.matching(NSPredicate(value:false)).firstMatch
    }
    private func scrollStep(_ app:XCUIApplication,up:Bool,leading:Bool=true){
        let scroll=pageScroll(app)
        guard scroll.exists,scroll.frame.height>scroll.frame.width else {
            if up{app.swipeUp()}else{app.swipeDown()}
            return
        }
        // Anchor gestures inside the scroll viewport and away from center
        // ornaments/nested horizontal strips; retain overlapping viewports.
        let x:CGFloat=leading ? 0.16:0.90
        let start=scroll.coordinate(withNormalizedOffset:CGVector(dx:x,dy:up ? 0.76:0.30))
        let end=scroll.coordinate(withNormalizedOffset:CGVector(dx:x,dy:up ? 0.30:0.76))
        start.press(forDuration:0.12,thenDragTo:end)
    }
    private func visibleEndpoint(_ app:XCUIApplication,_ item:XCUIElement)->Bool{
        guard item.exists else{return false}
        let scroll=pageScroll(app)
        guard scroll.exists,scroll.frame.height>scroll.frame.width else{return false}
        var viewport=scroll.frame.intersection(app.frame)
        // Exclude the persistent bottom navigation even if an accessibility
        // scroll frame extends behind the safe-area inset.
        let tab=app.buttons["首页"].firstMatch
        if tab.exists,tab.frame.minY>viewport.minY,tab.frame.minY<viewport.maxY{
            viewport.size.height=tab.frame.minY-viewport.minY
        }
        let frame=item.frame
        guard !viewport.isEmpty,!frame.isEmpty,viewport.contains(frame) else{return false}
        // Static text has no tap action; require its entire frame inside the
        // clipped viewport. Interactive endpoints must also be hittable.
        return item.elementType == .staticText || item.isHittable
    }
    private func bringIntoView(_ app:XCUIApplication,_ item:XCUIElement,up:Bool,max:Int=16)->Bool{
        for _ in 0..<max {
            if item.exists && item.isHittable{return true}
            scrollStep(app,up:up)
        }
        return item.exists && item.isHittable
    }
    private func captureUntil(_ app:XCUIApplication,_ prefix:String,end:XCUIElement,max:Int=24){
        var reached=false
        var previousFrame:CGRect?
        var leading=true
        for i in 0...max {
            shot(app,prefix+"-"+String(format:"%02d",i))
            let visible=visibleEndpoint(app,end)
            let frame=end.exists ? String(describing:end.frame) : "missing"
            let scroll=pageScroll(app)
            let viewport=scroll.exists ? String(describing:scroll.frame) : "missing"
            let tab=app.buttons["首页"].firstMatch
            let tabFrame=tab.exists ? String(describing:tab.frame) : "missing"
            print("XL_VISUAL_STEP \(prefix) \(i): visible=\(visible); endpoint=\(frame); scroll=\(viewport); tab=\(tabFrame)")
            if visible{reached=true;break}
            // #98 Qimen case: the original leading drag began inside the
            // topic Picker (x24...132, y557.3...591.6), and the end frame
            // stayed at y1149 for 22 steps. On stalled movement try the
            // opposite side, without changing the visible-end predicate.
            if end.exists{
                let current=end.frame
                if let previousFrame,abs(previousFrame.minY-current.minY)<1 {
                    leading.toggle()
                }
                previousFrame=current
            }
            if i<max{
                print("XL_VISUAL_DRAG \(prefix) \(i): side=\(leading ? "leading":"trailing")")
                scrollStep(app,up:true,leading:leading)
            }
        }
        let scroll=pageScroll(app)
        let endpoint=end.exists ? String(describing:end.frame) : "missing"
        let viewport=scroll.exists ? String(describing:scroll.frame) : "missing"
        let receipt=XCTAttachment(string:"\(prefix): end reached=\(reached); endpoint=\(endpoint); scroll=\(viewport); viewport tiles are unstitched")
        receipt.name=prefix+"-coverage";receipt.lifetime = .keepAlways;add(receipt)
        XCTAssertTrue(reached,"Expected visible end of "+prefix)
    }
    func testFivePageLowerSectionEvidence() throws {
        let app=XCUIApplication()
        app.launchArguments=["--xl22-ui-test","--xl22-reset"];app.launch()
        let edit=app.buttons["xl22.edit"];XCTAssertTrue(edit.waitForExistence(timeout:15));edit.tap()
        let name=app.textFields["xl22.name"];XCTAssertTrue(name.waitForExistence(timeout:20));name.tap();name.typeText("Audit Visual Evidence")
        app.buttons["xl22.create"].tap()
        let clock=app.textFields["xl22.clock"];XCTAssertTrue(clock.waitForExistence(timeout:10));clock.tap();clock.typeText("1990-01-01 12:00")
        app.buttons["xl22.save"].tap()
        XCTAssertTrue(app.staticTexts["xl22.home.pillars"].waitForExistence(timeout:15))
        captureUntil(app,"visual-home",end:app.staticTexts["传统文化研习 · 仅以已输入资料计算"],max:12)

        app.buttons["八字"].tap()
        XCTAssertTrue(app.staticTexts["xl22.bazi.receipt"].waitForExistence(timeout:15))
        captureUntil(app,"visual-bazi-chart",end:app.buttons["生成本地AI提示词"],max:20)
        let years=app.buttons["xl22.bazi.section.years"]
        XCTAssertTrue(bringIntoView(app,years,up:false,max:24));years.tap()
        captureUntil(app,"visual-bazi-years",end:app.buttons["生成本地AI提示词"],max:24)
        let relations=app.buttons["xl22.bazi.section.relations"]
        XCTAssertTrue(bringIntoView(app,years,up:false,max:24))
        if !relations.isHittable{years.swipeLeft()}
        XCTAssertTrue(relations.isHittable);relations.tap()
        captureUntil(app,"visual-bazi-relations",end:app.buttons["生成本地AI提示词"],max:20)
        let elements=app.buttons["xl22.bazi.section.elements"]
        XCTAssertTrue(bringIntoView(app,relations,up:false,max:24))
        if !elements.isHittable{relations.swipeLeft()}
        XCTAssertTrue(elements.isHittable);elements.tap()
        captureUntil(app,"visual-bazi-elements",end:app.buttons["生成本地AI提示词"],max:20)

        app.buttons["紫微"].tap()
        XCTAssertTrue(app.staticTexts["xl22.ziwei.receipt"].waitForExistence(timeout:15))
        captureUntil(app,"visual-ziwei-natal",end:app.staticTexts["xl22.ziwei.end"],max:24)
        let analysis=app.buttons["xl22.ziwei.section.analysis"]
        XCTAssertTrue(bringIntoView(app,analysis,up:false,max:24));analysis.tap()
        let ziwei=app.buttons["xl22.ziwei.workbench"]
        XCTAssertTrue(bringIntoView(app,ziwei,up:true,max:24));ziwei.tap()
        XCTAssertEqual(ziwei.value as? String,"已展开")
        captureUntil(app,"visual-ziwei-workbench",end:app.staticTexts["xl22.ziwei.end"],max:24)

        app.buttons["奇门"].tap()
        let calculate=app.buttons["xl22.qimen.calculate"]
        XCTAssertTrue(calculate.waitForExistence(timeout:10))
        XCTAssertTrue(bringIntoView(app,calculate,up:true));calculate.tap()
        XCTAssertTrue(app.staticTexts["xl22.qimen.receipt"].waitForExistence(timeout:15))
        let qimen=app.buttons["xl22.qimen.workbench"]
        captureUntil(app,"visual-qimen-grid",end:qimen,max:24)
        qimen.tap();XCTAssertEqual(qimen.value as? String,"已展开")
        let caseButton=app.buttons["xl22.qimen.case"]
        captureUntil(app,"visual-qimen-workbench",end:caseButton,max:24)
        caseButton.tap();XCTAssertEqual(caseButton.value as? String,"已展开")
        captureUntil(app,"visual-qimen-case",end:app.staticTexts["xl22.qimen.end"],max:24)

        try captureKanyu(app)
    }

    // Additive independent survey run: a preceding Qimen failure must not
    // prevent collection of the Kanyu regression and viewport evidence.
    func testKanyuLowerSectionEvidenceIndependently() throws {
        let app=XCUIApplication()
        app.launchArguments=["--xl22-ui-test","--xl22-reset"];app.launch()
        let edit=app.buttons["xl22.edit"];XCTAssertTrue(edit.waitForExistence(timeout:15));edit.tap()
        let name=app.textFields["xl22.name"];XCTAssertTrue(name.waitForExistence(timeout:20));name.tap();name.typeText("Audit Kanyu Evidence")
        app.buttons["xl22.create"].tap()
        let clock=app.textFields["xl22.clock"];XCTAssertTrue(clock.waitForExistence(timeout:10));clock.tap();clock.typeText("1990-01-01 12:00")
        app.buttons["xl22.save"].tap()
        XCTAssertTrue(app.staticTexts["xl22.home.pillars"].waitForExistence(timeout:15))
        try captureKanyu(app)
    }

    private func captureKanyu(_ app:XCUIApplication) throws {
        app.buttons["堪舆"].tap()
        let year=app.textFields["xl22.kanyu.year"]
        XCTAssertTrue(year.waitForExistence(timeout:10));year.tap();year.typeText("2024")
        let heading=app.textFields["xl22.kanyu.bearing"];heading.tap();heading.typeText("180")
        let survey=app.buttons["xl22.kanyu.calculate"]
        XCTAssertTrue(bringIntoView(app,survey,up:true));survey.tap()
        let receipt=app.staticTexts["xl22.kanyu.receipt"]
        XCTAssertTrue(receipt.waitForExistence(timeout:15));XCTAssertTrue(receipt.label.contains("午山子向"))
        let floor=app.buttons["xl22.kanyu.floorplan"]
        captureUntil(app,"visual-kanyu-chart",end:floor,max:24)
        floor.tap();XCTAssertEqual(floor.value as? String,"已展开")
        captureUntil(app,"visual-kanyu-workspace",end:app.buttons["生成本地AI提示词"],max:24)
    }
}
