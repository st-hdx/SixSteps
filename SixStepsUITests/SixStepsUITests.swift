import XCTest

final class SixStepsUITests: XCTestCase {

    /// アプリ側の Store.resetArgument と同じ綴りでなければ黙って素通りする。
    private let resetArgument = "-uiTestReset"

    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += [resetArgument]
        app.launch()
        return app
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// 起動して6種目が並ぶ。
    func testLaunchShowsSixExercises() throws {
        let app = launchApp()

        XCTAssertTrue(app.navigationBars["6種目10段"].waitForExistence(timeout: 10))
        for name in ["腕立て伏せ", "スクワット", "懸垂", "レッグレイズ", "ブリッジ", "逆立ち腕立て伏せ"] {
            XCTAssertTrue(app.staticTexts[name].exists, "\(name) が出ていない")
        }
    }

    /// 記録シートは初級の基準で開く。上級の基準で開くと初日に減らす操作になる。
    func testLogSheetOpensAtBeginnerStandard() throws {
        let app = launchApp()
        XCTAssertTrue(app.staticTexts["腕立て伏せ"].waitForExistence(timeout: 10))

        app.staticTexts["腕立て伏せ"].tap()
        app.buttons["記録する"].tap()
        XCTAssertTrue(app.navigationBars["記録する"].waitForExistence(timeout: 5))

        // 腕立てステップ1は 初級1セット×10回 / 上級3セット×50回
        XCTAssertTrue(app.staticTexts["10回"].exists, "初級の基準で開いていない")
        XCTAssertFalse(app.staticTexts["50回"].exists, "上級の基準で開いている")
        XCTAssertFalse(app.staticTexts["2セット目"].exists, "セット数が初級(1)になっていない")
    }

    /// 上級の基準を満たす記録を入れると、次のステップへ進む案内が出て、実際に進める。
    func testLoggingProgressionStandardUnlocksNextStep() throws {
        let app = launchApp()
        XCTAssertTrue(app.staticTexts["ブリッジ"].waitForExistence(timeout: 10))
        app.staticTexts["ブリッジ"].tap()

        // ステップ9(クロージングブリッジ)は 初級1セット×1回 / 上級2セット×6回 で、
        // 操作が軽いぶんテストが速い
        let step9 = app.staticTexts["クロージングブリッジ"]
        XCTAssertTrue(step9.waitForExistence(timeout: 5))
        step9.tap()

        app.buttons["記録する"].tap()
        XCTAssertTrue(app.navigationBars["記録する"].waitForExistence(timeout: 5))

        let increment = app.steppers.firstMatch.buttons.element(boundBy: 1)
        for _ in 0..<5 { increment.tap() }          // 1回 → 6回
        app.buttons["セットを足す"].tap()              // 2セット目も6回

        XCTAssertTrue(app.staticTexts["この内容で「上級」に届いている"].waitForExistence(timeout: 3),
                      "2セット×6回で上級に届いていない")
        app.buttons["保存"].tap()

        let advance = app.buttons["ステップ10へ進む"]
        XCTAssertTrue(advance.waitForExistence(timeout: 5), "進む案内が出ていない")
        advance.tap()

        XCTAssertTrue(app.staticTexts["立ち上がりブリッジ"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["ステップ10へ進む"].exists)
    }

    /// 基準に届かない記録では進む案内が出ない。
    func testLoggingBelowStandardDoesNotUnlock() throws {
        let app = launchApp()
        XCTAssertTrue(app.staticTexts["スクワット"].waitForExistence(timeout: 10))

        app.staticTexts["スクワット"].tap()
        app.buttons["記録する"].tap()
        XCTAssertTrue(app.navigationBars["記録する"].waitForExistence(timeout: 5))

        // 初級の基準(1セット×10回)のまま保存する。上級は3セット×50回なので届かない
        XCTAssertFalse(app.staticTexts["この内容で「上級」に届いている"].exists)
        app.buttons["保存"].tap()

        XCTAssertTrue(app.navigationBars["スクワット"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["ステップ2へ進む"].exists, "基準未達なのに進む案内が出た")
    }

    /// 記録は履歴に残る。
    func testLogAppearsInHistory() throws {
        let app = launchApp()
        XCTAssertTrue(app.staticTexts["腕立て伏せ"].waitForExistence(timeout: 10))

        app.staticTexts["腕立て伏せ"].tap()
        app.buttons["記録する"].tap()
        XCTAssertTrue(app.navigationBars["記録する"].waitForExistence(timeout: 5))
        app.buttons["保存"].tap()
        XCTAssertTrue(app.navigationBars["腕立て伏せ"].waitForExistence(timeout: 5))

        app.navigationBars["腕立て伏せ"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["6種目10段"].waitForExistence(timeout: 5))
        app.tabBars.buttons["履歴"].tap()

        XCTAssertTrue(app.navigationBars["履歴"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["腕立て伏せ　ステップ1"].waitForExistence(timeout: 5),
                      "履歴に記録が出ていない")
    }
}

extension SixStepsUITests {

    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// 画面を目で確かめるための撮影。判定はしない。
    func testCaptureScreens() throws {
        let app = launchApp()
        XCTAssertTrue(app.staticTexts["ブリッジ"].waitForExistence(timeout: 10))
        attach(app, "01-list")

        app.staticTexts["ブリッジ"].tap()
        XCTAssertTrue(app.navigationBars["ブリッジ"].waitForExistence(timeout: 5))
        attach(app, "02-detail")

        app.staticTexts["クロージングブリッジ"].tap()
        app.buttons["記録する"].tap()
        XCTAssertTrue(app.navigationBars["記録する"].waitForExistence(timeout: 5))
        attach(app, "03-log-sheet")

        let increment = app.steppers.firstMatch.buttons.element(boundBy: 1)
        for _ in 0..<5 { increment.tap() }
        app.buttons["セットを足す"].tap()
        attach(app, "04-log-sheet-met")

        app.buttons["保存"].tap()
        XCTAssertTrue(app.buttons["ステップ10へ進む"].waitForExistence(timeout: 5))
        attach(app, "05-can-advance")

        app.navigationBars["ブリッジ"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["6種目10段"].waitForExistence(timeout: 5))
        app.tabBars.buttons["履歴"].tap()
        XCTAssertTrue(app.navigationBars["履歴"].waitForExistence(timeout: 5))
        attach(app, "06-history")
    }
}
