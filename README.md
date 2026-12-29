# SixSteps（6種目10段）

自重トレーニングの進級を記録する、**自分用**のアプリ。公開はしていない。

6種目（腕立て伏せ・スクワット・懸垂・レッグレイズ・ブリッジ・逆立ち腕立て伏せ）に
それぞれ10段のステップがあり、各ステップに初級・中級・上級の3つの基準がある。
上級の基準を満たした記録が入ると、次のステップへ進む案内が出る。進むかどうかは自分で決める。

## 作った経緯と、公開しない理由

2026-12-30。プリズナートレーニングを始めるにあたって作った。公開を前提にしていないのは：

- **名前が使えない。** 「Convict Conditioning」「プリズナートレーニング」は書籍のブランド名で、
  版元のDragon Door自身が公式アプリを出している。既存の
  [Convict Conditioning Tracker](https://apps.apple.com/us/app/convict-conditioning-tracker/id952514500)（2015年〜）
  もある。アプリ名・キーワードに入れるとGuideline 5.2で落ちる
- **新規1本の期待値がほぼ0。** 2026年12月に公開した新作4本のうち、30日でDLが入ったのは1本1件だけ
- 筋トレ領域にはMuscleScoreが既にあり、30日DLは0

**3ヶ月使って自分が続いたら、そのとき公開を考える。** 名前を書籍から切り離す設計はその時点でやる。

## 基準の数字について

`Models/Exercise.swift` の10段の表は**目安として入れてあるだけで、本の表そのものではない。**
手元の本と違っていたら、設定画面でステップごとに直せる（直した値は端末に保存され、表より優先される）。

## 構成

- iOS 16.2 SDK（手元のXcode 14.2が上限）。SwiftDataは使えないのでUserDefaults + Codable
- 記録は端末のなかだけ。計測も課金も入れていない
- UIテスト6本。`-uiTestReset` を付けて起動すると保存を消してから始まる

```bash
xcodebuild -project SixSteps.xcodeproj -scheme SixSteps \
  -destination 'platform=iOS Simulator,name=iPhone 14 Pro' test
```

## 実機に入れる

手元のMac（macOS 12 / Xcode 14.2）から直接入れられるのは、iPhoneがiOS 16.2以下のときだけ。
それより新しければ Xcode Cloud → TestFlight を通す（ASCへのアプリ登録が要る）。
