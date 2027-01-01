import XCTest

final class SixStepsUITests: XCTestCase {

    /// アプリ側の Store.resetArgument と同じ綴りでなければ黙って素通りする。
    /// これを渡した起動では、保存が消え、計測も一切積まれない。
    private let resetArgument = "-uiTestReset"

    /// 送信だけ止めて、積むところまでは本番と同じに動かす引数
    /// (アプリ側 Store.analyticsDryRunArgument)。除外を裏返しから確かめるために使う。
    private let analyticsDryRunArgument = "-analyticsDryRun"

    /// 画面の文字列で判定するので、端末の言語を日本語に固定する。
    /// シミュレータを erase すると英語に戻り、日本語を探すテストが一斉に落ちる。
    private let japaneseArguments = ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]

    private func launchApp() -> XCUIApplication {
        launchApp(extraArguments: [resetArgument])
    }

    private func launchApp(extraArguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += japaneseArguments + extraArguments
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

        // 初級は1セット。上級(3セット)で開いていたら行が増えているはず。
        // 回数そのものは初期値の決め方を変えると動くので見ない
        XCTAssertTrue(app.staticTexts["1セット目"].exists)
        XCTAssertFalse(app.staticTexts["2セット目"].exists, "セット数が初級(1)になっていない")
    }

    /// 上級の基準を満たす記録を入れると、次のステップへ進む案内が出て、実際に進める。
    func testLoggingProgressionStandardUnlocksNextStep() throws {
        let app = launchApp()
        XCTAssertTrue(app.staticTexts["ブリッジ"].waitForExistence(timeout: 10))
        app.staticTexts["ブリッジ"].tap()

        // 終盤の段は目標回数が小さく、操作が軽いぶんテストが速い
        let step9 = app.staticTexts["クロージングブリッジ"]
        XCTAssertTrue(step9.waitForExistence(timeout: 5))
        step9.tap()

        app.buttons["記録する"].tap()
        XCTAssertTrue(app.navigationBars["記録する"].waitForExistence(timeout: 5))

        // 上級の目標を確実に超えるまで積む(目標値が変わっても通るように多めに叩く)
        let increment = app.steppers.firstMatch.buttons.element(boundBy: 1)
        for _ in 0..<25 { increment.tap() }
        app.buttons["セットを足す"].tap()              // 2セット目も同じ回数

        XCTAssertTrue(app.staticTexts["この内容で「上級」に届いている"].waitForExistence(timeout: 3),
                      "上級に届いていない")
        app.buttons["保存"].tap()

        let advance = app.buttons["ステップ10へ進む"]
        XCTAssertTrue(advance.waitForExistence(timeout: 5), "進む案内が出ていない")
        advance.tap()

        XCTAssertTrue(app.staticTexts["立ち上がりブリッジ"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["ステップ10へ進む"].exists)
    }

    /// 何セット目かで判定が変わらない。
    /// ウォームアップの軽いセットを1つ目に置く人が、規定セット数を満たしているのに
    /// 一生進級できなくなっていた(2026-12-30に修正)。
    func testProgressionDoesNotDependOnSetOrder() throws {
        let app = launchApp()
        XCTAssertTrue(app.staticTexts["ブリッジ"].waitForExistence(timeout: 10))
        app.staticTexts["ブリッジ"].tap()

        let step9 = app.staticTexts["クロージングブリッジ"]
        XCTAssertTrue(step9.waitForExistence(timeout: 5))
        step9.tap()
        app.buttons["記録する"].tap()
        XCTAssertTrue(app.navigationBars["記録する"].waitForExistence(timeout: 5))

        // 1セット目は初級の値のまま触らず、2・3セット目だけ上級を超えさせる
        app.buttons["セットを足す"].tap()
        app.buttons["セットを足す"].tap()
        for i in 1...2 {
            let increment = app.steppers.element(boundBy: i).buttons.element(boundBy: 1)
            for _ in 0..<12 { increment.tap() }
        }

        XCTAssertTrue(app.staticTexts["この内容で「上級」に届いている"].waitForExistence(timeout: 3),
                      "先頭の軽いセットのせいで上級に届かないと判定されている")
        app.buttons["保存"].tap()
        XCTAssertTrue(app.buttons["ステップ10へ進む"].waitForExistence(timeout: 5),
                      "規定セット数を満たしているのに進む案内が出ない")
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

    /// コースのタブに3つ並び、やる量の軽い順になっている。
    func testCoursesTabShowsThreePlans() throws {
        let app = launchApp()
        XCTAssertTrue(app.navigationBars["6種目10段"].waitForExistence(timeout: 10))

        app.tabBars.buttons["コース"].tap()
        XCTAssertTrue(app.navigationBars["おすすめのコース"].waitForExistence(timeout: 5))

        for name in ["はじめの4種目", "6種目を3日で", "1日1種目"] {
            XCTAssertTrue(app.staticTexts[name].exists, "\(name) が出ていない")
        }
        // どれが初心者向けかが、開かなくても分かること
        XCTAssertTrue(app.staticTexts["初心者向け"].exists)
        XCTAssertTrue(app.staticTexts["週2日・休み5日　1日2種目"].exists,
                      "週に何日やるコースなのかが一覧に出ていない")
    }

    /// 初心者のコースは、1週間のどの曜日に何をやり、どの日が休みかまで出る。
    /// **休みの日は行ごと省かない**(やる日だけ並ぶと毎日やるように読める)。
    func testStarterCourseShowsWeekdaysAndRestDays() throws {
        let app = launchApp()
        XCTAssertTrue(app.navigationBars["6種目10段"].waitForExistence(timeout: 10))
        app.tabBars.buttons["コース"].tap()

        let starter = app.staticTexts["はじめの4種目"]
        XCTAssertTrue(starter.waitForExistence(timeout: 5))
        starter.tap()
        XCTAssertTrue(app.navigationBars["はじめの4種目"].waitForExistence(timeout: 5))

        // 月=腕立て→レッグレイズ、木=懸垂→スクワット。番号がやる順
        for label in ["1. 腕立て伏せ", "2. レッグレイズ", "1. 懸垂", "2. スクワット"] {
            XCTAssertTrue(app.staticTexts[label].exists, "\(label) が出ていない")
        }
        for weekday in ["月", "木"] {
            XCTAssertTrue(app.staticTexts[weekday].exists, "\(weekday)曜の行が出ていない")
        }
        let rest = app.staticTexts.matching(NSPredicate(format: "label == %@", "休み")).count
        XCTAssertEqual(rest, 5, "休みの日が5日ぶん書かれていない")

        // いま何段目かが並び、そこから種目の画面へ入れる
        XCTAssertTrue(app.staticTexts["ステップ1　壁腕立て伏せ"].exists, "現在地が出ていない")
        app.staticTexts["1. 腕立て伏せ"].tap()
        XCTAssertTrue(app.navigationBars["腕立て伏せ"].waitForExistence(timeout: 5),
                      "コースから種目の画面へ入れない")
    }
    /// コースを選ぶと、種目の一覧の先頭に今日のぶんが出る。やめると消える。
    ///
    /// **今日が何曜日かはテストの実行日で変わる**ので、曜日そのものは決め打ちにしない。
    /// 「休み」と「今日のメニュー」のどちらか片方だけが出ていることを見る。
    func testSelectingCourseShowsTodaysMenu() throws {
        let app = launchApp()
        XCTAssertTrue(app.navigationBars["6種目10段"].waitForExistence(timeout: 10))

        // 選ぶ前は何も足されていない
        XCTAssertFalse(app.staticTexts["今日やること"].exists)

        app.tabBars.buttons["コース"].tap()
        let starter = app.staticTexts["はじめの4種目"]
        XCTAssertTrue(starter.waitForExistence(timeout: 5))
        starter.tap()
        XCTAssertTrue(app.navigationBars["はじめの4種目"].waitForExistence(timeout: 5))

        app.buttons["このコースにする"].tap()
        XCTAssertTrue(app.staticTexts["このコースにしている"].waitForExistence(timeout: 3),
                      "選んだことが画面に出ていない")

        app.tabBars.buttons["種目"].tap()
        XCTAssertTrue(app.staticTexts["今日やること"].waitForExistence(timeout: 5),
                      "一覧の先頭に今日のぶんが出ていない")

        let isRest = app.staticTexts["今日は休み"].exists
        let hasMenu = app.staticTexts["1. 腕立て伏せ"].exists || app.staticTexts["1. 懸垂"].exists
        XCTAssertTrue(isRest != hasMenu,
                      "休みの日と、やる日のメニューが、どちらも出ている/どちらも出ていない")

        // やめると元の一覧に戻る
        app.tabBars.buttons["コース"].tap()
        XCTAssertTrue(app.buttons["コースをやめる"].waitForExistence(timeout: 5))
        app.buttons["コースをやめる"].tap()
        app.tabBars.buttons["種目"].tap()
        XCTAssertFalse(app.staticTexts["今日やること"].exists, "やめたのに今日のぶんが残っている")
    }
}

// MARK: - 英語

extension SixStepsUITests {

    /// 英語で起動したときに、画面がちゃんと英語になっていること。
    ///
    /// Localizable.strings にキーが無いと、画面にはキーそのもの("list_footer")が出る。
    /// 日本語だけ見ていると気づけないので、代表的な文字列をここで押さえる。
    func testEnglishLocalization() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", resetArgument]
        app.launch()

        XCTAssertTrue(app.navigationBars["Six Steps"].waitForExistence(timeout: 10))
        for name in ["Pushups", "Squats", "Pullups", "Leg Raises", "Bridges", "Handstand Pushups"] {
            XCTAssertTrue(app.staticTexts[name].exists, "\(name) が英語で出ていない")
        }
        XCTAssertTrue(app.staticTexts["Step 1 · Wall Pushups"].exists, "段の名前が英語になっていない")
        XCTAssertTrue(app.staticTexts["No sessions yet"].exists)
        XCTAssertTrue(app.tabBars.buttons["History"].exists)

        // キーがそのまま出ていないこと(翻訳が引けていないときの見え方)
        for key in ["list_title", "list_footer", "exercise_pushup", "step_pushup_1", "tab_history"] {
            XCTAssertFalse(app.staticTexts[key].exists, "\(key) の翻訳が引けていない")
        }

        app.tabBars.buttons["Plans"].tap()
        XCTAssertTrue(app.navigationBars["Recommended plans"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["The first four"].exists)
        XCTAssertTrue(app.staticTexts["For beginners"].exists)
        app.staticTexts["The first four"].tap()
        XCTAssertTrue(app.navigationBars["The first four"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Rest"].exists, "休みの日が英語で出ていない")
        XCTAssertTrue(app.staticTexts["1. Pushups"].exists)
        for key in ["courses_title", "course_rest", "course_starter_why", "course_how_order"] {
            XCTAssertFalse(app.staticTexts[key].exists, "\(key) の翻訳が引けていない")
        }
        app.tabBars.buttons["Exercises"].tap()
        XCTAssertTrue(app.navigationBars["Six Steps"].waitForExistence(timeout: 5))

        app.staticTexts["Pushups"].tap()
        XCTAssertTrue(app.navigationBars["Pushups"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Step 1 of 10"].exists)
        XCTAssertTrue(app.staticTexts["Beginner"].exists)
        app.buttons["Log a session"].tap()
        XCTAssertTrue(app.navigationBars["Log a session"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Set 1"].exists)
    }
}

// MARK: - 計測の除外

/// 「UIテストのイベントが本番の集計に混ざらないこと」を確かめる。
///
/// 除外は“送っていないこと”なので、画面にも通信にも何も現れず、壊れても気づけない。
/// 他アプリでは引数の1文字違い(`-uiTestReset` / `-uitestReset`)で除外が効かず、
/// 実際にテストのイベントが本番に混ざった。ここではDEBUGビルドだけに入れた
/// 診断行(設定のいちばん下)を読んで、両方向から判定する。
extension SixStepsUITests {

    func testAnalyticsIsOffUnderUITestArgument() throws {
        let app = launchApp()           // -uiTestReset つき = 本番の集計から外れる起動
        saveOneLog(app)                 // 本番なら app_open と log_saved が積まれる操作

        openSettings(app)
        XCTAssertTrue(scrollTo(app.staticTexts["analytics=off"], in: app),
                      "UIテストからの起動なのに計測が止まっていない")
        XCTAssertTrue(scrollTo(app.staticTexts["queued=0"], in: app),
                      "除外されているのにイベントが積まれている")
        XCTAssertTrue(scrollTo(app.staticTexts["last=-"], in: app),
                      "除外されているのに track() を通ったイベントがある")
    }

    /// 裏返しの確認。引数が無ければ同じ操作でちゃんと積まれる
    /// (常に止まっているだけ、という作りになっていないこと)。
    /// 送信そのものは -analyticsDryRun で止めてあるので、本番には何も飛ばない。
    func testAnalyticsQueuesEventsWithoutTheUITestArgument() throws {
        let app = launchApp(extraArguments: [analyticsDryRunArgument])
        saveOneLog(app)

        openSettings(app)
        XCTAssertTrue(scrollTo(app.staticTexts["analytics=dryrun"], in: app),
                      "計測が動く状態で起動できていない")
        XCTAssertTrue(scrollTo(app.staticTexts["queued=2"], in: app),
                      "app_open と log_saved の2件が積まれていない")
        // 属性まで見る。種目・ステップ番号・到達段階が載っていなければ、
        // 届いても「どの段で記録されたか」が読めない。
        XCTAssertTrue(scrollTo(app.staticTexts["last=log_saved exercise=pushup level=beginner step=1"], in: app),
                      "log_saved の属性が期待どおりでない")
    }

    // MARK: 共通の操作

    private func saveOneLog(_ app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts["腕立て伏せ"].waitForExistence(timeout: 10))
        app.staticTexts["腕立て伏せ"].tap()
        app.buttons["記録する"].tap()
        XCTAssertTrue(app.navigationBars["記録する"].waitForExistence(timeout: 5))
        app.buttons["保存"].tap()
        XCTAssertTrue(app.navigationBars["腕立て伏せ"].waitForExistence(timeout: 5))
        app.navigationBars["腕立て伏せ"].buttons.element(boundBy: 0).tap()
    }

    private func openSettings(_ app: XCUIApplication) {
        let list = app.navigationBars["6種目10段"]
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        list.buttons["設定"].tap()
        XCTAssertTrue(app.navigationBars["設定"].waitForExistence(timeout: 5))
    }

    /// Listは画面外の行を作らないことがある。見つかるまで数回スクロールする。
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        if element.waitForExistence(timeout: 3) { return true }
        for _ in 0..<5 {
            app.swipeUp()
            if element.exists { return true }
        }
        return false
    }
}

/// ストア用スクリーンショットの撮影。判定はしない。
///
/// 撮った絵は .xcresult の添付として残るので、`tools/capture_store_screenshots.sh` が
/// そこから取り出して見出し帯を合成する。言語はシミュレータの設定ではなく
/// 起動引数で切り替える(シミュレータを erase すると設定が英語に戻るため)。
struct StoreShotLabels {
    let code: String
    let languageArguments: [String]
    let listTitle: String
    let bridge: String
    let closingBridge: String
    let pushup: String
    let squat: String
    let logButton: String
    let addSet: String
    let save: String
    let advanceToStep10: String
    let historyTab: String
    let historyTitle: String
    let coursesTab: String
    let starterCourse: String

    static let japanese = StoreShotLabels(
        code: "ja",
        languageArguments: ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"],
        listTitle: "6種目10段", bridge: "ブリッジ", closingBridge: "クロージングブリッジ",
        pushup: "腕立て伏せ", squat: "スクワット",
        logButton: "記録する", addSet: "セットを足す", save: "保存",
        advanceToStep10: "ステップ10へ進む",
        historyTab: "履歴", historyTitle: "履歴",
        coursesTab: "コース", starterCourse: "はじめの4種目")

    static let english = StoreShotLabels(
        code: "en",
        languageArguments: ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"],
        listTitle: "Six Steps", bridge: "Bridges", closingBridge: "Closing Bridges",
        pushup: "Pushups", squat: "Squats",
        logButton: "Log a session", addSet: "Add a set", save: "Save",
        advanceToStep10: "Move up to step 10",
        historyTab: "History", historyTitle: "History",
        coursesTab: "Plans", starterCourse: "The first four")
}

extension SixStepsUITests {

    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// 種目を開いて1回記録し、一覧へ戻る。一覧に「到達した段階」を出すために使う。
    private func logOnce(_ app: XCUIApplication, _ labels: StoreShotLabels, exercise: String) {
        app.staticTexts[exercise].tap()
        XCTAssertTrue(app.navigationBars[exercise].waitForExistence(timeout: 5))
        app.buttons[labels.logButton].tap()
        XCTAssertTrue(app.navigationBars[labels.logButton].waitForExistence(timeout: 5))
        app.buttons[labels.save].tap()
        XCTAssertTrue(app.navigationBars[exercise].waitForExistence(timeout: 5))
        app.navigationBars[exercise].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars[labels.listTitle].waitForExistence(timeout: 5))
    }

    private func captureStoreScreens(_ labels: StoreShotLabels) {
        let app = XCUIApplication()
        app.launchArguments += labels.languageArguments + [resetArgument]
        app.launch()
        XCTAssertTrue(app.staticTexts[labels.bridge].waitForExistence(timeout: 10))

        // 終盤の段まで進めて、記録シートと「次へ進める」状態を作る
        app.staticTexts[labels.bridge].tap()
        XCTAssertTrue(app.navigationBars[labels.bridge].waitForExistence(timeout: 5))
        app.staticTexts[labels.closingBridge].tap()
        app.buttons[labels.logButton].tap()
        XCTAssertTrue(app.navigationBars[labels.logButton].waitForExistence(timeout: 5))

        let increment = app.steppers.firstMatch.buttons.element(boundBy: 1)
        for _ in 0..<25 { increment.tap() }
        app.buttons[labels.addSet].tap()
        attach(app, "03-log-\(labels.code)")

        app.buttons[labels.save].tap()
        XCTAssertTrue(app.buttons[labels.advanceToStep10].waitForExistence(timeout: 5))
        attach(app, "02-detail-\(labels.code)")

        app.navigationBars[labels.bridge].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars[labels.listTitle].waitForExistence(timeout: 5))

        // 一覧に複数種目の進み具合が並ぶようにする
        logOnce(app, labels, exercise: labels.pushup)
        logOnce(app, labels, exercise: labels.squat)
        attach(app, "01-list-\(labels.code)")

        app.tabBars.buttons[labels.historyTab].tap()
        XCTAssertTrue(app.navigationBars[labels.historyTitle].waitForExistence(timeout: 5))
        attach(app, "04-history-\(labels.code)")

        // 初心者のコースは1週間ぶん出るので、曜日と休みが入った状態で撮る
        app.tabBars.buttons[labels.coursesTab].tap()
        let starter = app.staticTexts[labels.starterCourse]
        XCTAssertTrue(starter.waitForExistence(timeout: 5))
        starter.tap()
        XCTAssertTrue(app.navigationBars[labels.starterCourse].waitForExistence(timeout: 5))
        attach(app, "05-course-\(labels.code)")
    }

    func testCaptureStoreScreensJapanese() throws {
        captureStoreScreens(.japanese)
    }

    func testCaptureStoreScreensEnglish() throws {
        captureStoreScreens(.english)
    }
}
