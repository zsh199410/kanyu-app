import XCTest

/// Separate diagnostic; existing frozen release tests are unchanged.
final class V3ProArtDiagnosticUITests: XCTestCase {
    func testHomeArtReadyAndScroll() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN", "-v5.theme", "song", "-v3ArtDiagnostics"]
        app.launch()
        let tab = app.buttons["locked.global.tab_home"]
        XCTAssertTrue(tab.waitForExistence(timeout: 15))
        tab.tap()
        let probe = app.staticTexts["v3.art.rendered"]
        XCTAssertTrue(probe.waitForExistence(timeout: 15), "Render probe absent")
        let top = ["HeaderHomeLandscape", "MascotDaoistFan", "HomeLotus"].map { "lv_pro_" + $0 }
        let core = ["HomeCoreZiwei", "HomeCoreQimen"].map { "lv_pro_" + $0 }
        func ready(_ names: [String]) -> Bool {
            let predicate = NSPredicate { _, _ in
                let value = probe.value as? String ?? ""
                let seen = Set(value.split(separator: ",").map(String.init))
                return names.allSatisfy { seen.contains($0) }
            }
            return XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: nil)], timeout: 12) == .completed
        }
        func capture(_ name: String) {
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
        }
        XCTAssertTrue(ready(top), "Header, mascot or lotus never reached Image branch: \(String(describing: probe.value))")
        capture("pro-home-header-loaded")
        if !ready(core) { app.swipeUp() }
        XCTAssertTrue(ready(top + core), "Home core art not rendered: \(String(describing: probe.value))")
        capture("pro-home-core-loaded")
        for index in 1...5 {
            app.swipeUp()
            capture("pro-home-scroll-\(index)")
        }
        for key in ["bazi", "ziwei", "qimen", "fengshui"] {
            let next = app.buttons["locked.global.tab_" + key]
            XCTAssertTrue(next.waitForExistence(timeout: 15))
            next.tap()
            capture("pro-\(key)-top")
            for index in 1...4 {
                app.swipeUp()
                capture("pro-\(key)-scroll-\(index)")
            }
        }
        app.terminate()
    }
}
