import XCTest

/// Additional release evidence on the real default V3 shell. No changes to
/// frozen historical tests and no synthetic accessibility controls.
final class V3ReleaseEvidenceUITests: XCTestCase {
    private let fixture = "00000000-0000-4000-8000-000000005000"
    private func launch(_ theme: String = "song") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", theme,
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
        app.launch()
        return app
    }
    private func reveal(_ target: XCUIElement, _ app: XCUIApplication) {
        for direction in [true, false] {
            for _ in 0..<16 {
                if target.exists && target.isHittable { return }
                let scroll = app.scrollViews.firstMatch
                XCTAssertTrue(scroll.exists)
                if direction { scroll.swipeUp() } else { scroll.swipeDown() }
            }
        }
        XCTFail("Unreachable real element: " + target.identifier)
    }
    private func assertOwner(_ app: XCUIApplication, _ id: String) {
        let owner = app.staticTexts[id]
        XCTAssertTrue(owner.waitForExistence(timeout: 20))
        XCTAssertEqual(owner.value as? String, fixture)
        print("Actual owner UUID: " + (owner.value as? String ?? "missing"))
    }
    private func back(_ app: XCUIApplication) {
        let button = app.navigationBars.firstMatch.buttons.element(boundBy: 0)
        XCTAssertTrue(button.waitForExistence(timeout: 10) && button.isHittable)
        button.tap()
    }
    private func shot(_ app: XCUIApplication, _ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name; a.lifetime = .keepAlways; add(a)
    }
    private func share(_ app: XCUIApplication, _ button: XCUIElement, _ name: String) {
        reveal(button, app); button.tap()
        XCTAssertTrue(app.popovers.firstMatch.waitForExistence(timeout: 15) ||
            app.sheets.firstMatch.waitForExistence(timeout: 3) ||
            app.otherElements["ActivityListView"].exists)
        shot(app, name)
        let close = app.buttons["header.closeButton"]
        if close.waitForExistence(timeout: 5) && close.isHittable { close.tap() }
        else if app.buttons["取消"].exists { app.buttons["取消"].tap() }
        else if app.otherElements["PopoverDismissRegion"].firstMatch.exists {
            app.otherElements["PopoverDismissRegion"].firstMatch.tap()
        } else if app.popovers.firstMatch.exists { app.popovers.firstMatch.swipeDown() }
        else if app.sheets.firstMatch.exists { app.sheets.firstMatch.swipeDown() }
        XCTAssertTrue(app.popovers.firstMatch.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.otherElements["ActivityListView"].waitForNonExistence(timeout: 10))
    }

    func testPremiumPosterReRenderAndRealShare() {
        continueAfterFailure = false
        let app = launch(); defer { app.terminate() }
        app.buttons["locked.global.tab_bazi"].tap()
        assertOwner(app, "locked.bazi.result.owner")
        let entry = app.buttons["locked.bazi.poster"]
        reveal(entry, app)
        XCTAssertEqual(entry.value as? String, fixture)
        entry.tap()
        let picker = app.buttons["海报款式"]
        let shareButton = app.buttons["分享海报"]
        XCTAssertTrue(shareButton.waitForExistence(timeout: 40))
        reveal(picker, app); picker.tap()
        let premium = app.buttons["尊享预测单"]
        XCTAssertTrue(premium.waitForExistence(timeout: 10))
        premium.tap()
        XCTAssertTrue(shareButton.waitForExistence(timeout: 60))
        XCTAssertTrue((picker.label + " " + (picker.value as? String ?? "")).contains("尊享预测单"))
        XCTAssertTrue(app.images.matching(NSPredicate(format: "label == %@", "当前命主正式海报预览")).firstMatch.exists)
        let photo = app.buttons["保存到相册"]
        reveal(photo, app); photo.tap()
        XCTAssertTrue(app.staticTexts["已存入相册"].waitForExistence(timeout: 30))
        share(app, shareButton, "v3-premium-poster-actual-share")
        back(app)
        assertOwner(app, "locked.bazi.result.owner")
        // Runner must additionally collect the newly generated -yucedan-pid PNG,
        // verify actual bytes, SHA256 and dimensions; UI alone is insufficient.
    }

    func testSavedPDFGalleryPageCountAndRelaunch() {
        continueAfterFailure = false
        let app = launch(); defer { app.terminate() }
        func reports() {
            let reports = app.buttons["locked.home.reports"]
            reveal(reports, app); reports.tap()
            assertOwner(app, "locked.reports.owner")
        }
        reports()
        let generateEntry = app.buttons["locked.reports.generate"]
        reveal(generateEntry, app); generateEntry.tap()
        let generate = app.buttons["生成命书文件"]
        reveal(generate, app); generate.tap()
        XCTAssertTrue(app.buttons["分享命书文件"].waitForExistence(timeout: 60))
        back(app)
        assertOwner(app, "locked.reports.owner")
        let preview = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND identifier ENDSWITH %@", "locked.reports.preview.", ".pdf")).firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 20))
        reveal(preview, app)
        let identifier = preview.identifier
        XCTAssertTrue(app.progressIndicators["读取当前命主报告"].waitForNonExistence(timeout: 10))
        shot(app, "v3-real-saved-publication-gallery")
        preview.tap()
        let count = app.staticTexts["locked.reports.pdf.page_count"]
        XCTAssertTrue(count.waitForExistence(timeout: 20))
        let pages = Int(count.value as? String ?? "")
        XCTAssertNotNil(pages)
        XCTAssertGreaterThan(pages ?? 0, 0)
        XCTAssertFalse(app.staticTexts["locked.reports.pdf.error"].exists)
        print("Actual PDF page count: " + (count.value as? String ?? "missing"))
        shot(app, "v3-real-pdf-pages")
        app.buttons["完成"].tap()
        app.terminate(); app.launch()
        reports()
        let saved = app.buttons[identifier]
        XCTAssertTrue(saved.waitForExistence(timeout: 20), "Actual saved report must survive app restart")
        reveal(saved, app)
        let file = String(identifier.dropFirst("locked.reports.preview.".count))
        share(app, app.buttons["locked.reports.share." + file], "v3-persisted-pdf-share")
        assertOwner(app, "locked.reports.owner")
    }

    func testFourThemeNativeLayoutReceipts() throws {
        continueAfterFailure = false
        for theme in ["song", "night", "celadon", "collection"] {
            let app = launch(theme)
            defer { app.terminate() }
            assertOwner(app, "locked.home.owner")
            let screen = app.frame
            XCTAssertGreaterThan(screen.width, 0)
            XCTAssertGreaterThan(screen.height, 0)
            var frames: [String: [String: Double]] = [:]
            func record(_ id: String, _ element: XCUIElement) {
                XCTAssertTrue(element.waitForExistence(timeout: 15), id)
                let f = element.frame
                XCTAssertTrue(f.width.isFinite && f.height.isFinite && f.minX.isFinite && f.minY.isFinite)
                XCTAssertGreaterThan(f.width, 0, id)
                XCTAssertGreaterThan(f.height, 0, id)
                frames[id] = ["x": f.minX, "y": f.minY, "width": f.width, "height": f.height]
            }
            let allTabs = ["home", "bazi", "ziwei", "qimen", "fengshui"]
            for key in allTabs {
                let id = "locked.global.tab_" + key
                let tab = app.buttons[id]
                record(id, tab)
                XCTAssertTrue(tab.isHittable, id)
                XCTAssertGreaterThanOrEqual(tab.frame.height, 44)
                XCTAssertTrue(screen.contains(tab.frame), id)
            }
            let tabs = allTabs.map { app.buttons["locked.global.tab_" + $0].frame }
            for i in 1..<tabs.count {
                XCTAssertGreaterThanOrEqual(tabs[i].minX + 1, tabs[i-1].maxX)
            }
            record("home.scroll", app.scrollViews["home.scroll"])
            record("workspace.workbench", app.descendants(matching: .any).matching(identifier: "workspace.workbench").firstMatch)
            record("locked.home", app.descendants(matching: .any).matching(identifier: "locked.home").firstMatch)
            for key in ["bazi", "ziwei", "qimen", "fengshui"] {
                app.buttons["locked.global.tab_" + key].tap()
                let id = "locked." + key + ".page"
                record(id, app.descendants(matching: .any).matching(identifier: id).firstMatch)
                if key == "bazi" || key == "ziwei" { assertOwner(app, "locked.chart.owner") }
                XCTAssertFalse(app.alerts.firstMatch.exists)
                XCTAssertFalse(XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch.exists)
                shot(app, "v3-layout-" + theme + "-" + key)
            }
            let receipt: [String: Any] = ["theme": theme, "fixtureOwner": fixture,
                "screen": ["width": screen.width, "height": screen.height],
                "frames": frames, "visualApproval": false,
                "metricStatus": "Native frame and tab hit-target checks; locked reference comparison still required"]
            let attachment = XCTAttachment(data: try JSONSerialization.data(withJSONObject: receipt, options: [.prettyPrinted, .sortedKeys]), uniformTypeIdentifier: "public.json")
            attachment.name = "v3-layout-receipt-" + theme
            attachment.lifetime = .keepAlways
            add(attachment)
            app.terminate()
        }
    }
}
