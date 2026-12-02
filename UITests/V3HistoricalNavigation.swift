import XCTest

// Navigate only real visible production controls; no test shell or hidden proxies.
func v3SelectTab(_ app: XCUIApplication, _ key: String) {
    let tab = app.buttons["locked.global.tab_" + key]
    XCTAssertTrue(tab.waitForExistence(timeout: 15) && tab.isHittable, key)
    tab.tap()
    XCTAssertTrue(tab.isSelected, key)
}

func v3Reveal(_ app: XCUIApplication, _ target: XCUIElement) {
    for upward in [true, false] {
        for _ in 0..<16 {
            if target.exists && target.isHittable { return }
            let scroll = app.scrollViews.firstMatch
            XCTAssertTrue(scroll.exists, target.identifier)
            if upward { scroll.swipeUp() } else { scroll.swipeDown() }
        }
    }
    XCTFail("Unreachable real V3 control: " + target.identifier)
}

func v3ReturnHome(_ app: XCUIApplication) {
    v3SelectTab(app, "home")
    let root = app.scrollViews["home.scroll"]
    // A focused search exposes Close before BackButton. Dismiss search, then
    // pop the real navigation stack; never treat Close as a return to the root.
    for _ in 0..<6 {
        if root.exists && root.isHittable { return }
        let bar = app.navigationBars.firstMatch
        let back = bar.buttons["BackButton"]
        let close = bar.buttons["Close"]
        if close.exists && close.isHittable {
            close.tap()
        } else {
            XCTAssertTrue(back.waitForExistence(timeout: 10) && back.isHittable,
                          "No real BackButton while home root is absent")
            back.tap()
        }
        if root.waitForExistence(timeout: 2) && root.isHittable { return }
    }
    XCTAssertTrue(root.waitForExistence(timeout: 10) && root.isHittable,
                  "Expected actual home scroll after closing search and returning")
}

func v3OpenHomeDestination(_ app: XCUIApplication, _ id: String) {
    v3ReturnHome(app)
    let entry = app.buttons[id]
    v3Reveal(app, entry)
    XCTAssertTrue(entry.exists && entry.isHittable, id)
    entry.tap()
}

func v3FeatureBounds(_ app: XCUIApplication) -> [String: Double] {
    var union = CGRect.null
    for key in ["bazi", "ziwei", "qimen", "fengshui"] {
        let element = app.buttons["locked.home." + key]
        if element.exists { union = union.union(element.frame) }
    }
    guard !union.isNull else { return [:] }
    return ["x": Double(union.minX), "y": Double(union.minY), "width": Double(union.width), "height": Double(union.height)]
}
