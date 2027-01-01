# SixSteps（6種目10段）

自重トレーニングの進級を記録するiOSアプリ。無料・App内課金なし・広告なし。

6種目（腕立て伏せ・スクワット・懸垂・レッグレイズ・ブリッジ・逆立ち腕立て伏せ）に
それぞれ10段のステップがあり、各ステップに初級・中級・上級の3つの目標がある。
上級の目標を満たす記録が入ると、次のステップへ進む案内が出る。**進むかどうかは自分で決める**
（自動では進めない）。

「どの種目をどの順で、週に何回やるのか」が決まらない人向けに、**おすすめのコースを3つ**
（週2日の「はじめの4種目」／週3日の「6種目を3日で」／週6日の「1日1種目」）用意してある。
曜日ごとにやる種目とやる順、**休みの日まで1週間ぶん並べる**（`Models/Course.swift`）。
コースを選ぶと、種目一覧の先頭に**今日やるぶんだけ**が出る（休みの日は「今日は休み」と次の日）。
コースが決めるのは週の組み方だけで、10段の中身も目標回数も現在地も動かさない。

## 名前と目標回数についての線引き（重要）

着想元の書籍シリーズは版元自身が公式アプリを出しており、既存の非公式トラッカーもある。
**Guideline 5.2（知的財産）で落ちないよう、次の線を引いてある。崩さないこと。**

- `Convict Conditioning` / `プリズナートレーニング` / `Paul Wade` / `Dragon Door` などの語は、
  アプリ名・サブタイトル・キーワード・説明文・スクリーンショットの文字・サポートページの
  **どこにも入れない**（出典を匂わせる言い回しも含む）
- **10段の目標回数は書籍の表ではない。** `Models/Exercise.swift` の
  `ExerciseCatalog.standards(for:step:)` が、段の難しさと種目の性質から機械的に出している。
  本の数字で使いたい人は、設定画面からステップごとに入れられる
- 段の名前（壁腕立て伏せ、片手腕立て伏せ 等）は自重トレーニングで広く使われている動作の
  呼び名なので使えるが、説明文では10段を列挙しない
- **コースの週割りも書籍のプログラムではない。** `Models/Course.swift` に書いた4つの条件
  （系統を同じ日に偏らせない／同じ系統を2日続けない／1日2種目まで／軽い順に並べる）だけで
  決めている。書籍のプログラムの呼び名もコース名に使わない

詳しくは `docs/app-store-listing.md` の「商標・知的財産の線引き」を参照。

## 構成

- iOS 16.2 SDK（手元のXcode 14.2が上限）。SwiftDataは使えないのでUserDefaults + Codable
- 記録は端末のなかだけ。送っているのは匿名の利用状況データのみ
  （イベント名・種目・ステップ番号・到達段階・開いた/選んだコース。回数や日付そのものは送らない）
- 計測は既存の ikigai-proxy Worker に相乗り（`app=sixsteps`）
- 日英ローカライズ済み。UIテスト12本

```bash
cd ~/Develop/SixSteps
xcodebuild -project SixSteps.xcodeproj -scheme SixSteps \
  -destination 'platform=iOS Simulator,name=iPhone 14 Pro' test
```

## ストア用スクリーンショット

```bash
xcodebuild -project SixSteps.xcodeproj -scheme SixSteps \
  -destination 'platform=iOS Simulator,name=iPhone 14 Pro' \
  -only-testing:SixStepsUITests/SixStepsUITests/testCaptureStoreScreensJapanese \
  -only-testing:SixStepsUITests/SixStepsUITests/testCaptureStoreScreensEnglish \
  -resultBundlePath /tmp/shots.xcresult test
tools/extract_shots.sh /tmp/shots.xcresult Screenshots/raw
/usr/local/bin/python3.12 tools/caption_screenshots.py
```

出来上がりは `Screenshots/{ja,en}/*.png`（1179×2556、ASCの必須サイズ）。
**製品ページの一覧では横221pxまで縮むので、端末の中の本文は原理的に読めない。**
伝えたいことは見出し帯に書く（`CAPTIONS` を編集する）。

## ビルドと配布

手元のMac（macOS 12 / Xcode 14.2）からは提出できない。**ビルドは Xcode Cloud**
（Apple会費に月25時間含まれ、停止中のGitHub Actionsとは別勘定）。

- サポートURL: https://st-hdx.github.io/BloomJournal/sixsteps-support.html
- プライバシーポリシーURL: https://st-hdx.github.io/BloomJournal/sixsteps-privacy.html
- ソースは `~/Develop/BloomJournal/docs/sixsteps-{support,privacy}.html`

## 公開後にやること

1. `ReviewPrompt.appStoreID` に数字のApp Store IDを入れる（空のあいだはOS標準ダイアログに
   フォールバックする）
2. `app-revenue-check/SKILL.md` の対象アプリ表、`check_iap_state.py` の `APPS`、
   `check_funnel.py` の `APPS`（第3要素は `sixsteps`）の**3箇所を揃える**
