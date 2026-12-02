import XCTest

/// Produces an actual saved publication through the public UI in the isolated
/// visual simulator. It deliberately remains there for the following theme captures.
final class V5ArchiveCreationUITests: XCTestCase {
    func testGenerateRealPublicationAndShowSavedWorkGallery() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-v5.theme", "song", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
        app.launch()
        XCTAssertTrue(app.buttons["locked.home.switch"].waitForExistence(timeout: 10))
        let selected = app.staticTexts["locked.home.owner"]
        XCTAssertTrue(selected.waitForExistence(timeout: 10))
        XCTAssertTrue((selected.value as? String ?? "").contains("00000000-0000-4000-8000-000000005000"))
        v3OpenHomeDestination(app, "locked.home.reports")
        let generateEntry = app.buttons["locked.reports.generate"]
        XCTAssertTrue(generateEntry.waitForExistence(timeout: 10));v3Reveal(app, generateEntry);generateEntry.tap()
        func reveal(_ element: XCUIElement) {
            for _ in 0..<10 {
                if element.exists && element.isHittable { return }
                app.scrollViews.firstMatch.swipeUp()
            }
            XCTFail("Public publication control is unreachable")
        }
        let generate = app.buttons["生成命书文件"]
        reveal(generate);generate.tap()
        XCTAssertTrue(app.buttons["分享命书文件"].waitForExistence(timeout: 30), "Actual ReportBuilder export did not complete")
        app.navigationBars.firstMatch.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["个人命书"].waitForExistence(timeout: 10))
        app.scrollViews.firstMatch.swipeDown()
        let preview = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "locked.reports.preview.")).firstMatch
        reveal(preview)
        XCTAssertTrue(preview.exists && preview.isHittable, "The generated UUID-owned file must appear as a real saved work")
        let reportLoading = app.progressIndicators["读取当前命主报告"].firstMatch
        XCTAssertTrue(reportLoading.waitForNonExistence(timeout: 10), "Report list remained loading")
        let loading = app.progressIndicators["读取作品"].firstMatch
        XCTAssertTrue(loading.waitForNonExistence(timeout: 10), "Saved work preview remained loading")
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "v5-real-saved-publication-gallery";attachment.lifetime = .keepAlways;add(attachment)
        app.terminate()
    }
}
