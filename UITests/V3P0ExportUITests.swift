import XCTest

/// Native file generation and export, without sample files or production bypasses.
final class V3P0ExportUITests: XCTestCase {
    private let fixture = "00000000-0000-4000-8000-000000005000"
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", "song", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        return app
    }
    private func reveal(_ target: XCUIElement, in app: XCUIApplication, attempts: Int = 20) {
        for _ in 0..<attempts {
            if target.exists && target.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(target.exists && target.isHittable, target.identifier)
    }
    private func shot(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
    private func dismissShare(_ app: XCUIApplication) {
        let close = app.buttons["header.closeButton"]
        if close.waitForExistence(timeout: 5) && close.isHittable { close.tap() }
        else if app.buttons["取消"].exists { app.buttons["取消"].tap() }
        else if app.otherElements["PopoverDismissRegion"].firstMatch.exists { app.otherElements["PopoverDismissRegion"].firstMatch.tap() }
        else if app.popovers.firstMatch.exists { app.popovers.firstMatch.swipeDown() }
        else if app.sheets.firstMatch.exists { app.sheets.firstMatch.swipeDown() }
        XCTAssertTrue(app.popovers.firstMatch.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 10))
    }
    private func assertShare(_ app: XCUIApplication) {
        XCTAssertTrue(app.popovers.firstMatch.waitForExistence(timeout: 15) || app.sheets.firstMatch.waitForExistence(timeout: 3) || app.otherElements["ActivityListView"].exists)
    }
    func testRealBaziPosterSaveAndRepeatedShare() throws {
        continueAfterFailure = false
        let app = launch(); defer { app.terminate() }
        app.buttons["locked.global.tab_bazi"].tap()
        let result = app.staticTexts["locked.bazi.result.owner"]
        XCTAssertTrue(result.waitForExistence(timeout: 20))
        XCTAssertEqual(result.value as? String, fixture)
        let entry = app.buttons["locked.bazi.poster"]
        reveal(entry, in: app)
        XCTAssertEqual(entry.value as? String, fixture); entry.tap()
        let photo = app.buttons["保存到相册"]
        let share = app.buttons["分享海报"]
        XCTAssertTrue(share.waitForExistence(timeout: 40))
        reveal(photo, in: app, attempts: 35); photo.tap()
        XCTAssertTrue(app.staticTexts["已存入相册"].waitForExistence(timeout: 30))
        for i in 0..<2 {
            if !share.isHittable { app.swipeDown() }
            XCTAssertTrue(share.isHittable); share.tap()
            assertShare(app); shot(app, name: "v3-bazi-real-share-" + String(i))
            dismissShare(app)
            XCTAssertTrue(share.exists && share.isEnabled)
        }
        app.navigationBars.firstMatch.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(result.waitForExistence(timeout: 15))
        XCTAssertEqual(result.value as? String, fixture)
    }
    func testRealPDFGenerationPreviewAndShare() throws {
        continueAfterFailure = false
        let app = launch(); defer { app.terminate() }
        let reports = app.buttons["locked.home.reports"]
        reveal(reports, in: app); reports.tap()
        let owner = app.staticTexts["locked.reports.owner"]
        XCTAssertTrue(owner.waitForExistence(timeout: 10))
        XCTAssertEqual(owner.value as? String, fixture)
        let generateEntry = app.buttons["locked.reports.generate"]
        XCTAssertTrue(generateEntry.waitForExistence(timeout: 10)); generateEntry.tap()
        let generate = app.buttons["生成命书文件"]
        reveal(generate, in: app); generate.tap()
        let initialShare = app.buttons["分享命书文件"]
        XCTAssertTrue(initialShare.waitForExistence(timeout: 60), "Actual PDF was not generated")
        app.navigationBars.firstMatch.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(owner.waitForExistence(timeout: 15))
        let previews = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND identifier ENDSWITH %@", "locked.reports.preview.", ".pdf"))
        let preview = previews.firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 20))
        reveal(preview, in: app); let filename = String(preview.identifier.dropFirst("locked.reports.preview.".count))
        preview.tap()
        let done = app.buttons.matching(NSPredicate(format: "label IN %@", ["完成", "Done"])).firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 15), "Native Quick Look did not present")
        shot(app, name: "v3-real-pdf-preview")
        done.tap()
        XCTAssertTrue(owner.waitForExistence(timeout: 10)); XCTAssertEqual(owner.value as? String, fixture)
        let share = app.buttons["locked.reports.share." + filename]
        reveal(share, in: app); share.tap()
        assertShare(app); shot(app, name: "v3-real-pdf-system-share"); dismissShare(app)
        XCTAssertTrue(owner.waitForExistence(timeout: 10)); XCTAssertEqual(owner.value as? String, fixture)
    }
}
