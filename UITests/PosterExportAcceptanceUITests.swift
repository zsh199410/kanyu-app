import XCTest

/// QA 导出验收 UI 截图测试（独立 QA 分支 qa/poster-export-acceptance-20261117）。
/// 任务二：真实 App 内的业务入口（八字/紫微/合参 tab）＋八字海报页＋分享流程截图。
/// 附件经现有 xcresulttool 导出步进 build/screenshots（注明模拟器，xcresult 自带设备信息）。
/// 依据：八字 tab 有 TextField“命主姓名（可留空）”与“立即排盘”按钮；海报入口 hub 卡
/// “命盘海报导出”与速览链接“出预测单海报 ›”；PosterSheetView 的 ShareLink 在 fileURL
/// 非空时显示，八字 sheet 无归属门禁（render 无条件归档），故无人物档案也能走到分享。
final class PosterExportAcceptanceUITests: XCTestCase {
    private func shot(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// 等待海报渲染完成再断言分享按钮：分享按钮出现即成功；失败卡片出现即按渲染失败报错；
    /// 保存按钮出现而分享按钮不出现，说明渲染已完成但 ShareLink 标签查不到（另类失败，需修标签）。
    /// 渲染是主线程同步 1080px 光栅化（PosterSheetView.render 经 PosterRasterizer.render＋
    /// 等海报渲染完成并滚到底部，等到分享按钮出现。
    /// 根因（Build #467 失败时刻证据已核实，run 44020882050）：
    /// 渲染本身不慢——失败时刻录屏三帧（t=105/135/148s）完全相同，海报已完整渲染
    /// （王小明四柱＋五行条＋解盘文字全在屏上），且失败时刻 UI 层级里预览图在、无进度条、无失败卡，
    /// 就是没有分享按钮。原因是分享／保存按钮在 7 页长图底部、LazyVStack 里，不滚到底根本不会实例化，
    /// 光等多久都没用。所以每轮查不到就上滑滚向底部再查；120 秒是上限，不是“渲染要 120 秒”。
    /// 这不是放宽断言——分享按钮仍必须出现。失败卡片（“重新生成海报”按钮）
    /// 与保存按钮（“保存到相册”，与分享按钮同属 fileURL != nil 分支）用于区分“渲染失败”与“标签问题”。
    /// Build #491 失败定论：5 次短 swipeUp 只滚到 90%（滚动条 6 页 90%），第 5 次后 App 60 秒以上
    /// 不进入 idle，第 6 次 waitForExistence 快照评估逐次超时（:34 报错），重进修法从未执行；
    /// 改为一次长拖拽（0.85→0.15）、最多 4 次，断言不变。
    /// Build #498 失败定论：4 次长拖拽全部执行但只滚到 20%（滚动条边滚边长：7 页→15 页，
    /// 500 px/s 慢速拖拽无惯性、每下只挪约 1 个版面），120 秒内按钮与失败卡片均未出现（:56 设计内
    /// 超时断言），重进修法仍未执行；#488 曾证 swipeUp 甩动每下约 1.5 个版面。故改回 swipeUp、
    /// 上限放宽至 12 次（以 120 秒 deadline 为实际 bound，12 次约 60 秒），断言不变。
    private func waitForPosterRender(_ app: XCUIApplication, timeout: TimeInterval = 120) {
        let shareButton = app.buttons["分享海报"]
        let retryButton = app.buttons["重新生成海报"]
        let saveButton = app.buttons["保存到相册"]
        let deadline = Date().addingTimeInterval(timeout)
        var swipes = 0
        while Date() < deadline && swipes < 12 {
            if shareButton.waitForExistence(timeout: 2) { return }
            if retryButton.exists {
                XCTFail("海报渲染失败（已显示重新生成卡片），不是超时")
                return
            }
            if saveButton.exists {
                XCTFail("海报已渲染完成（保存到相册已出现）但「分享海报」按钮无法按标签查到，疑似 ShareLink 无障碍标签问题")
                return
            }
            // 分享按钮在 6 页长图的 LazyVStack 底部，未滚到底不会实例化：上滑甩动滚向底部再查。
            // 长拖拽（Build #498：4 次只到 20%，文档边滚边长到 15 页）不如 swipeUp 甩动
            // （#488 曾 4 下找到按钮，约 1.5 个版面/下）；上限 12 次，120 秒 deadline 为实际 bound。
            // 渲染未完成时内容只有进度条，滑动无影响；渲染失败时内容短，滑动无影响。
            app.swipeUp()
            swipes += 1
        }
        XCTFail("海报渲染超时（120 秒内分享按钮与失败卡片均未出现）")
    }

    func testPosterBusinessEntriesAndShareFlow() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDone", "YES", "-AppleLanguages", "(zh-Hans)"]
        addUIInterruptionMonitor(withDescription: "系统权限") { alert in
            for title in ["使用App时允许", "使用 App 时允许", "Allow While Using App", "允许一次", "Allow Once", "好", "OK"] {
                if alert.buttons[title].exists { alert.buttons[title].tap(); return true }
            }
            return false
        }
        app.launch()

        // 业务入口：八字 tab → 输入虚构人名 → 立即排盘。
        let baziTab = app.buttons["locked.global.tab_bazi"]
        XCTAssertTrue(baziTab.waitForExistence(timeout: 30), "八字 tab 未出现")
        baziTab.tap()
        let manualEntry = app.buttons["locked.bazi.manual"]
        v3Reveal(app, manualEntry); manualEntry.tap()
        let nameField = app.textFields["命主姓名（可留空）"]
        for _ in 0..<5 {
            if nameField.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(nameField.waitForExistence(timeout: 10), "姓名输入框未出现")
        nameField.tap()
        nameField.typeText("王小明")
        let calcButton = app.buttons["立即排盘"]
        XCTAssertTrue(calcButton.waitForExistence(timeout: 10), "立即排盘按钮未出现")
        calcButton.tap()
        let baziWorkspace = app.descendants(matching: .any).matching(identifier: "locked.manual.result.pillars").firstMatch
        XCTAssertTrue(baziWorkspace.waitForExistence(timeout: 30), "八字排盘结果未出现")
        shot(app, name: "entry-bazi-result")

        // 海报页：hub 卡“命盘海报导出”（找不到时回落速览链接“出预测单海报 ›”）。
        let posterEntry = app.buttons["locked.manual.poster"]
        if posterEntry.waitForExistence(timeout: 30) {
            v3Reveal(app, posterEntry); posterEntry.tap()
        } else {
            let altEntry = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "出预测单海报")).firstMatch
            XCTAssertTrue(altEntry.waitForExistence(timeout: 10), "海报入口未出现")
            altEntry.tap()
        }
        XCTAssertTrue(app.navigationBars["命盘海报"].waitForExistence(timeout: 30), "命盘海报页未出现")
        waitForPosterRender(app)
        let shareButton = app.buttons["分享海报"]
        XCTAssertTrue(shareButton.exists, "分享海报按钮未出现（渲染未完成）")
        shot(app, name: "sheet-bazi-song")

        // 分享流程：点分享 → 系统分享 sheet 截图 → 关闭。
        // 失败定论（Build #471 取证）：系统分享 sheet 在 iOS 27 以 Popover 呈现，非 Sheet；
        // 失败时刻层级与录屏均显示分享 sheet 已完整出现（Reminders/Preview/More、Copy/Save Image），
        // 只是 app.sheets 永远匹配不到 Popover。先等 Popover，再回落 Sheet，断言强度不变。
        shareButton.tap()
        let popoverAppeared = app.popovers.firstMatch.waitForExistence(timeout: 15)
        let sheetAppeared = popoverAppeared || app.sheets.firstMatch.waitForExistence(timeout: 2)
        XCTAssertTrue(sheetAppeared, "系统分享 sheet 未出现")
        shot(app, name: "share-bazi")
        // 关闭分享 sheet：iOS 27 的分享 sheet 是 Popover；先点「取消」按钮（若存在），
        // 再点系统 dismiss 区域，最后回落 swipeDown；关闭后确认 Popover 已消失再继续。
        // Build #500 定论：DismissRegion 点按可能被吞（t=208.75s 点按，sheet 在 t=209s 与 t=258s
        // 录屏帧中完整未动，:127 的 exists==0 等待超时）；本轮 sheet 中「取消」按钮不存在
        // （三次存在检查均 false，录屏帧中亦无取消行），故“取消优先”分支走不到。
        // 点按后若 Popover 仍在，重试一次关闭（同顺序），再进 5 秒 exists==0 确认；断言本身不动。
        for _ in 0..<2 {
            let cancelButton = app.buttons["取消"]
            if cancelButton.waitForExistence(timeout: 3) {
                cancelButton.tap()
            } else if app.otherElements["PopoverDismissRegion"].firstMatch.waitForExistence(timeout: 3) {
                app.otherElements["PopoverDismissRegion"].firstMatch.tap()
            } else {
                app.swipeDown()
            }
            if !app.popovers.firstMatch.waitForExistence(timeout: 2) { break }
        }
        let sheetGone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.popovers.firstMatch, handler: nil)
        wait(for: [sheetGone], timeout: 5)

        // 尊享款式：切款式 Picker 到“尊享预测单”，等重渲染后截图。
        // 回到页顶：Picker("海报款式") 在 LazyVStack 第一项（页顶，PosterModule.swift:1411），分享 sheet 关闭后
        // 页面仍停在底部，屏外项不会实例化（Build #474 失败定论，与 #467 同类）。
        // Build #488 失败定论：swipeDown 滚回顶部后 App 60 秒以上不进入 idle，后续 waitForExistence 的快照评估
        // 逐次超时（重试 257.56s、288.62s，:125 报错），循环走不到第二次滑动；一次滑动只挪约 1 个版面，
        // 6 页海报靠滑动回顶不可靠。改为返回重进：页顶初载时选择器在树内（#474 t≈149s 已证 y=136 可见），断言不变。
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(baziWorkspace.waitForExistence(timeout: 30), "返回后八字排盘结果未出现")
        if posterEntry.waitForExistence(timeout: 30) {
            v3Reveal(app, posterEntry); posterEntry.tap()
        } else {
            let altEntry = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "出预测单海报")).firstMatch
            XCTAssertTrue(altEntry.waitForExistence(timeout: 10), "海报入口未出现")
            altEntry.tap()
        }
        XCTAssertTrue(app.navigationBars["命盘海报"].waitForExistence(timeout: 30), "命盘海报页未出现")
        waitForPosterRender(app)
        // Build #502 定论：第二遍 waitForPosterRender 的 4 次上滑把页顶的 Picker 滑出屏顶并反实例化
        // （失败分层快照 C403D9F1 t≈192s 中“海报款式”0 次；t=161s 帧与分层快照 A14307AB 中 y=136 可见，
        // 分享按钮则在树内 y=865.3）。先有界轮询滚回顶部再等选择器；断言本身不动。
        // 注意 #488 教训：不用裸 .exists 轮询（滑动后 App 失活会致快照评估超时），用有界 waitForExistence。
        // Build #504 定论：滚回顶部已生效（10 次 swipeDown 后选择器在屏可见），但 app.buttons["海报款式"]
        // 精确匹配永远命中不了 menu Picker 的复合 label「海报款式, 宋纸青黛版」（产品未设 accessibilityIdentifier）。
        // 改用 label CONTAINS 查询（同文件 :147 先例）；断言本身不动。产品侧同步给 Picker 加 identifier，两者并行。
        let stylePicker = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "海报款式")).firstMatch
        for _ in 0..<10 {
            if stylePicker.waitForExistence(timeout: 3) { break }
            app.swipeDown()
        }
        XCTAssertTrue(stylePicker.waitForExistence(timeout: 10), "海报款式选择器未出现")
        // Identify the actual old exported PNG and its real share control before switching.
        let exportReceipt = app.staticTexts["locked.poster.export.receipt"]
        XCTAssertTrue(exportReceipt.waitForExistence(timeout: 10))
        guard let oldStyle = shareButton.value as? String,
              let oldDigest = exportReceipt.value as? String else {
            XCTFail("旧海报缺少真实款式或文件摘要"); return
        }
        XCTAssertFalse(oldStyle.isEmpty)
        XCTAssertNotEqual(oldStyle, "尊享预测单")
        XCTAssertTrue(oldDigest.count == 64 && oldDigest.allSatisfy(\.isHexDigit))
        XCTAssertTrue(exportReceipt.label.contains(oldStyle))
        let oldShare = app.buttons.matching(NSPredicate(format: "label == %@ AND value == %@", "分享海报", oldStyle)).firstMatch
        XCTAssertTrue(oldShare.exists && oldShare.isEnabled)
        print("POSTER_FILE_BEFORE style=\(oldStyle) sha256=\(oldDigest)")
        stylePicker.tap()
        let premiumOption = app.buttons["尊享预测单"]
        XCTAssertTrue(premiumOption.waitForExistence(timeout: 10), "尊享预测单选项未出现")
        premiumOption.tap()
        // 先等旧分享按钮消失（重渲染已开始），再等新渲染完成，避免误认旧图。
        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: oldShare, handler: nil)
        wait(for: [gone], timeout: 10)
        waitForPosterRender(app)
        XCTAssertTrue(shareButton.exists, "尊享款式重渲染后分享按钮未出现")
        XCTAssertTrue(shareButton.isEnabled)
        XCTAssertEqual(shareButton.value as? String, "尊享预测单")
        XCTAssertTrue(exportReceipt.waitForExistence(timeout: 10))
        XCTAssertTrue(exportReceipt.label.contains("尊享预测单"))
        guard let newDigest = exportReceipt.value as? String else {
            XCTFail("尊享海报缺少真实文件摘要"); return
        }
        XCTAssertTrue(newDigest.count == 64 && newDigest.allSatisfy(\.isHexDigit))
        XCTAssertNotEqual(newDigest, oldDigest, "尊享款式必须生成不同的实际PNG")
        let evidence = "old=\(oldStyle) sha256=\(oldDigest)\nnew=尊享预测单 sha256=\(newDigest)"
        print("POSTER_FILE_AFTER " + evidence)
        let attachment = XCTAttachment(string: evidence)
        attachment.name = "actual-poster-file-identity"; attachment.lifetime = .keepAlways
        add(attachment)
        shot(app, name: "sheet-premium-yucedan")

        // 返回后依次截图紫微、合参业务入口（不深入填表流程）。
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let ziweiTab = app.buttons["locked.global.tab_ziwei"]
        XCTAssertTrue(ziweiTab.waitForExistence(timeout: 30), "紫微 tab 未出现")
        ziweiTab.tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "locked.ziwei.page").firstMatch.waitForExistence(timeout: 10), "紫微页未出现")
        shot(app, name: "entry-ziwei")
        let hecanTab = app.buttons["locked.global.tab_home"]
        XCTAssertTrue(hecanTab.waitForExistence(timeout: 30), "合参 tab 未出现")
        hecanTab.tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "workspace.workbench").firstMatch.waitForExistence(timeout: 10), "合参页未出现")
        shot(app, name: "entry-hecan")
    }
}
