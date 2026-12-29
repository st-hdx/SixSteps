# SixSteps（6種目10段 / Six Steps）

自重トレーニングの進級を記録するアプリ。無料・課金なし。

6種目（腕立て伏せ・スクワット・懸垂・レッグレイズ・ブリッジ・逆立ち腕立て伏せ）に
それぞれ10段のステップがあり、各ステップに初級・中級・上級の3つの基準がある。
上級の基準を満たした記録が入ると、次のステップへ進む案内が出る。進むかどうかは自分で決める。

## 名前について（公開するときの制約）

「Convict Conditioning」「プリズナートレーニング」は書籍のブランド名で、版元のDragon Door自身が
公式アプリを出している。**アプリ名・サブタイトル・キーワード・説明文に入れるとGuideline 5.2で落ちる。**
このアプリの名前（SixSteps / 6ステップ）と段の呼び名は、書籍から切り離した一般的な動作名で揃えてある。

## 基準の数字について

`Models/Exercise.swift` の目標回数は、**段の難しさと種目の性質だけから機械的に決めた目安**で、
特定の本やプログラムの表を写したものではない。手元の本やコーチの指示と違っていたら、
設定画面でステップごとに直せる（直した値は端末に保存され、初期値より優先される）。

## 構成

- iOS 16.2 SDK（手元のXcode 14.2が上限）。SwiftDataは使えないので UserDefaults + Codable
- 記録は端末のなか（`Services/Store.swift`）。外に出るのは計測イベントだけ
- 日本語・英語（`Resources/ja.lproj` / `Resources/en.lproj`）。
  **UI文字列はすべて Localizable.strings にある。** 段の名前と種目名もキーで持ち、
  モデル（`ProgressionStep.name`）に入っているのは翻訳済みの文字列ではなくキー
- 計測は `Services/Analytics.swift`。既存の ikigai-proxy Worker に相乗り（`app=sixsteps`）
- UIテスト8本。`-uiTestReset` を付けて起動すると保存を消してから始まり、**計測も一切積まれない**

```bash
xcodebuild -project SixSteps.xcodeproj -scheme SixSteps \
  -destination 'platform=iOS Simulator,name=iPhone 14 Pro' test
```

### 計測

送るのは4つだけ。課金が無いので paywall 系は持たない。

| イベント | 属性 |
|---|---|
| `app_open` | なし |
| `log_saved` | `exercise` / `step`(1〜10) / `level`(beginner・intermediate・progression・none) |
| `step_advanced` | `exercise` / `step`(進んだ先) |
| `rate_tapped` | なし |

記録の中身（セットごとの回数・秒数・日付）と、直した基準の値は送らない。
送信キューは端末（UserDefaults）に残るので、保存した直後にアプリを落とされても消えない。

**UIテストの除外**は `Store.isUITestRun` ただ1箇所で決める。綴りを他の場所に書き写さないこと
（他アプリで `-uiTestReset` と `-uitestReset` の1文字違いが黙って素通りし、テストのイベントが
本番の集計に混ざった事故がある）。効いていることは
`testAnalyticsIsOffUnderUITestArgument` と `testAnalyticsQueuesEventsWithoutTheUITestArgument`
の2本で両方向から見る（DEBUGビルドの設定画面いちばん下に `analytics=` / `queued=` / `last=` の
診断行が出る。Releaseビルドには入らない）。

## 公開前に残っていること

- ASCにアプリを登録する（新規アプリの登録は画面からしかできない）。登録したら
  **`ReviewPrompt.appStoreID` に数字のApp Store IDを入れる**（空のあいだは設定の
  「レビューを書く」がOS標準のダイアログにフォールバックする）
- App Privacy（ストア側の申告）を `SixSteps/PrivacyInfo.xcprivacy` と揃える
- スクリーンショット（必須は中型ディスプレイ 1179×2556 / 1206×2622）
- 公開したら `app-revenue-check/SKILL.md` の対象アプリ表、`check_iap_state.py` の `APPS`、
  `check_funnel.py` の `APPS` の3箇所に追加する（`check_funnel.py` の第3要素は `sixsteps`）

## 実機に入れる

手元のMac（macOS 12 / Xcode 14.2）から直接入れられるのは、iPhoneがiOS 16.2以下のときだけ。
それより新しければ Xcode Cloud → TestFlight を通す（ASCへのアプリ登録が要る）。
