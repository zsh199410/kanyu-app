import XCTest

/// Additional native V3 regression coverage. Historical suites remain unchanged.
/// This suite never changes the launch shell or injects generated results.
final class V3ReleaseCompatibilityUITests: XCTestCase {
    private let owner = "00000000-0000-4000-8000-000000005000"

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        // No forced v5.theme: the persisted selection must survive process restart.
        app.launchArguments = ["-onboardingDone", "YES", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        return app
    }
    private func reveal(_ target: XCUIElement, in app: XCUIApplication) {
        for direction in [true, false] {
            for _ in 0..<16 {
                if target.exists && target.isHittable { return }
                let scroll = app.scrollViews.firstMatch
                XCTAssertTrue(scroll.exists)
                if direction { scroll.swipeUp() } else { scroll.swipeDown() }
            }
        }
        XCTFail("Unreachable real control: " + target.identifier)
    }
    private func back(_ app: XCUIApplication) {
        let button = app.navigationBars.firstMatch.buttons.element(boundBy: 0)
        XCTAssertTrue(button.waitForExistence(timeout: 10) && button.isHittable)
        button.tap()
    }
    private func assertOwner(_ app: XCUIApplication, id: String = "locked.home.owner") {
        let element = app.staticTexts[id]
        XCTAssertTrue(element.waitForExistence(timeout: 15))
        XCTAssertEqual(element.value as? String, owner)
        print("Verified actual owner: " + (element.value as? String ?? "missing"))
    }
    private func shot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
    private func appearance(_ app: XCUIApplication) {
        let settings = app.buttons["全局设置与功能"]
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
        settings.tap()
        let entry = app.buttons["外观"]
        reveal(entry, in: app); entry.tap()
        XCTAssertTrue(app.navigationBars["四时外观"].waitForExistence(timeout: 10))
    }
    func testInAppThemePersistenceAndLearningGuide() {
        continueAfterFailure = false
        let app = launch(); defer { app.terminate() }
        assertOwner(app)
        appearance(app)
        let night = app.buttons["玄夜星河 Pro"]
        reveal(night, in: app); night.tap()
        XCTAssertTrue(night.isSelected)
        XCTAssertTrue(app.navigationBars["四时外观"].exists)
        app.terminate(); app.launch()
        assertOwner(app)
        appearance(app)
        reveal(night, in: app)
        XCTAssertTrue(night.isSelected, "Real app preference must survive restart")
        shot(app, "v3-theme-persistence")
        let song = app.buttons["宋韵雅集 Pro"]
        reveal(song, in: app); song.tap()
        XCTAssertTrue(song.isSelected)
        back(app); back(app)
        assertOwner(app)
        let guide = app.buttons["home.learning"]
        reveal(guide, in: app); guide.tap()
        XCTAssertTrue(app.navigationBars["白话使用指南"].waitForExistence(timeout: 15))
        shot(app, "v3-real-learning-guide")
    }
    func testFormalBaziGalleryPhotoAndRepeatedShare() {
        continueAfterFailure = false
        let app = launch(); defer { app.terminate() }
        assertOwner(app)
        let reports = app.buttons["locked.home.reports"]
        reveal(reports, in: app); reports.tap()
        assertOwner(app, id: "locked.reports.owner")
        let gallery = app.buttons["locked.reports.gallery"]
        reveal(gallery, in: app); gallery.tap()
        XCTAssertTrue(app.navigationBars["海报作品库"].waitForExistence(timeout: 10))
        for kind in ["palm", "bazi", "ziwei", "premium"] {
            let row = app.buttons["poster.gallery.open." + kind]
            reveal(row, in: app)
            XCTAssertTrue(row.exists && row.isHittable)
        }
        let bazi = app.buttons["poster.gallery.open.bazi"]
        reveal(bazi, in: app); bazi.tap()
        let personal = app.buttons["poster.gallery.dynamic.bazi"]
        reveal(personal, in: app); personal.tap()
        let export = app.buttons["poster.dynamic.export"]
        XCTAssertTrue(export.waitForExistence(timeout: 30))
        reveal(export, in: app)
        XCTAssertTrue(export.isEnabled)
        XCTAssertFalse(app.otherElements["poster.dynamic.unavailable"].exists)
        let photo = app.buttons["v5.poster.savePhoto"]
        reveal(photo, in: app); photo.tap()
        let receipt = app.staticTexts["v5.poster.photoReceipt"]
        XCTAssertTrue(receipt.waitForExistence(timeout: 30))
        XCTAssertEqual(receipt.label, "已存入相册")
        for i in 0..<2 {
            reveal(export, in: app); export.tap()
            let activity = app.otherElements["ActivityListView"]
            let close = app.buttons["header.closeButton"]
            let image = app.cells.matching(NSPredicate(format: "label IN %@", ["Save Image", "存储图像", "保存图像", "保存图片"])).firstMatch
            let file = app.cells.matching(NSPredicate(format: "label IN %@", ["Save to Files", "存储到文件", "存储至文件", "保存到文件"])).firstMatch
            let ready = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                activity.exists && image.exists && file.exists && close.exists && close.isHittable
            }, object: activity)
            XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 15), .completed)
            XCTAssertTrue(image.isEnabled && file.isEnabled)
            let title = app.otherElements["LP.CaptionBar.TopCaption"]
            let name = app.otherElements["LP.CaptionBar.BottomCaption"]
            XCTAssertTrue(title.exists); XCTAssertEqual(title.label, "八字古风长卷")
            XCTAssertTrue(name.exists); XCTAssertTrue(name.label.hasPrefix("kanyu-bazi-"))
            shot(app, "v3-formal-bazi-share-" + String(i))
            close.tap()
            XCTAssertTrue(activity.waitForNonExistence(timeout: 5))
            XCTAssertTrue(export.exists && export.isEnabled)
        }
        back(app); back(app); back(app)
        assertOwner(app, id: "locked.reports.owner")
    }
}
