> **【2026-12-30 更新】このファイルは貼れる状態です。** 下の3点はすべて対応が済んでいます。
>
> 1. **英語UIが入りました。** UI文字列・種目名・10段の名前がすべて日英にあります
>    （UIテスト `testEnglishLocalization` で確認済み）。英語の掲載文を出して問題ありません。
> 2. **App Privacyは「収集する」で申告します。** 匿名の計測を入れたので
>    「Data Not Collected」では**虚偽申告になります**。申告内容は下の「App Privacy」の表のとおり。
>    `PrivacyInfo.xcprivacy` は実装に合わせて書き直し済みで、説明文からも `no analytics` /
>    「計測も」の記述を削除済みです。**ASCの申告をこの表と食い違わせないこと。**
> 3. **レビュー導線が入りました。** 設定の「レビューを書く」と、記録5/20/60件での評価ダイアログ。
>    → **ASCでアプリを登録したら `ReviewPrompt.appStoreID` に数字のApp Store IDを入れること。**
>    空のあいだはOS標準のダイアログにフォールバックします（releaseへの引き継ぎ事項）。
>
> サポートURL・プライバシーポリシーURLも用意済み（下記）。商標の線引き（Guideline 5.2）と
> 期待値の章は、そのまま有効です。

---

# App Store 掲載情報（SixSteps）

App Store Connect に手で貼り付ける。fastlane の metadata は持っていない。
ASC のアプリレコードはまだ無い（登録は ASC の画面でしか作れない）。

---

## 先に片づける3つ（文言より前の話）

この文言は貼れる状態にしてあるが、**英語側はこのまま出すと不整合になる。**

1. **アプリのUIに英語が1文字も無い。**
   `Resources/en.lproj/Localizable.strings` は **0バイト**。画面の文字列は
   `Text("いまここ")` のように Swift のソースに日本語で直書きしてある。
   英語で見えるのは `InfoPlist.strings` のアプリ名（`SixSteps`）だけ。
   → 英語の掲載文を出すと、英語圏のユーザーは日本語だけの画面に着地する。
   却下はされないが、評価0件の新作が★1を1つ貰うと平均★1になる。
   **英語側を本命にするなら、UIの英語化が文言より先。**
2. **プライバシー申告のファイルが他アプリの使い回し。**
   `PrivacyInfo.xcprivacy` が DeviceID・ProductInteraction・診断データを
   「分析目的で収集する」と申告していて、コメントには `items.json` や
   `AnalyticsService.swift`、「ペイウォール表示・購入結果」まで書いてある。
   SixSteps には **URLSession も StoreKit も計測も入っていない**（grepで確認済み）。
   → ASCのApp Privacyは「データを収集しない」が正。先にこのファイルを直す。
   収集しないことは製品ページに表示されるので、**掲載上はむしろ売りになる。**
3. ~~**サポートURLが無い。**~~ → **2026-12-30に解決済み。** 公開リポジトリ BloomJournal の
   GitHub Pages に、日英併記のページを1枚ずつ置いた（どちらも200で確認済み）。
   - サポート: `https://st-hdx.github.io/BloomJournal/sixsteps-support.html`
   - プライバシーポリシー: `https://st-hdx.github.io/BloomJournal/sixsteps-privacy.html`
   ソースは `~/Develop/BloomJournal/docs/sixsteps-{support,privacy}.html`。
   **ASCではロケールごとに入れる欄があるので、日英の両方に同じURLを入れること**
   （後からロケールを足すとURL欄が空のまま残る）。

---

## 基本情報

| 項目 | 内容 |
|---|---|
| Bundle ID | `com.PandaGiken.SixSteps` |
| App ID | 未取得（ASCでのアプリ登録がまだ） |
| カテゴリ | ヘルスケア/フィットネス |
| 価格 | 無料（App内課金なし・広告なし） |
| バージョン | 1.0 |
| 対応言語 | **現状は日本語のみ**（上の1を参照） |
| 最低iOS | 16.0 |

---

## 商標・知的財産の線引き（Guideline 5.2）

着想元の書籍シリーズは版元自身が公式アプリを出しており、既存の非公式トラッカーもある。
**以下の語は、アプリ名・サブタイトル・キーワード・説明文・プロモーションテキスト・
スクリーンショットの文字・アイコン・サポートページの、どこにも入れない。**

- `Convict Conditioning` / `プリズナートレーニング` / `プリズナー` / `Prison` / `Convict`
- `Paul Wade` / `Coach Wade` / `Dragon Door`
- 「あの本の」「囚人の」のように出典を匂わせる言い回し全般
- 書籍の10段の表そのもの（本アプリの初期値は段の難しさから機械的に出した目安であって、
  表の転載ではない。説明文にも表は載せない）
- 書籍のプログラム（週何日・どの種目を組み合わせるかの呼び名つきの週割り）。アプリ内の
  「おすすめのコース」3つは `Models/Course.swift` に書いた条件だけから組んだもので、
  **コース名も書籍の呼び名を使っていない**

使う一般語は `calisthenics` / `bodyweight` / `自重トレーニング` / `筋トレ`。
段の名前（壁腕立て伏せ、片手腕立て伏せ 等）は自重トレーニングで広く使われている
動作の呼び名なので使えるが、**説明文では両端を1例挙げるに留め、10段を列挙しない。**

---

## アプリ名 / サブタイトル

English（本命）:

```
SixSteps: Calisthenics Tracker
Bodyweight training, 10 levels
```

名前 30/30字、サブタイトル 30/30字。いずれも上限ちょうどで空きなし。
一番重い名前欄に `calisthenics`（この分野の最大の検索語）を入れ、
2番目に重いサブタイトルに `bodyweight` と `training` を置いた。
`SixSteps` 単体だと8字で22字を捨てることになるので避けた。

日本語:

```
6ステップ - 自重トレーニング10段の記録
腕立て・懸垂・スクワットを10段で進める
```

名前 22/30字、サブタイトル 20/30字。
アプリ内の表示名（`InfoPlist.strings` の `6ステップ`）と頭を揃えてある。
日本語で一番検索される種目名3つをサブタイトル（2番目に重い欄）に置いた。

### 同名アプリの確認（2026-12-30、iTunes Search APIで照合）

- `SixSteps` の完全一致は **無い**。
- 近いのは `6 Step`（COMPANY TAWAHIJ、Business、評価0件）。カテゴリが違うので衝突しない。
- `LifeMap` のときのような「単体名が他社使用中」の事態は起きていない。
- ただし **分野の競合は強い**（下の「期待値」参照）。

---

## キーワード（100字以内）

English:

```
push,pull,up,squat,handstand,bridge,leg,raise,abs,core,home,gym,workout,strength,reps,progression
```

**97/100字。** 名前・サブタイトルに入れた語（sixsteps, six, steps, calisthenics,
tracker, bodyweight, training, levels）は1つも再掲していない。
すべてカンマ区切りの単語単位にしてあるので、`push`+`up`、`pull`+`up`、`leg`+`raise`、
`home`+`workout`、`strength`+`training`（training はサブタイトル側）のように
Appleが欄をまたいで組み合わせる。

日本語:

```
筋トレ,宅トレ,自宅,器具なし,ジム不要,懸垂,チンニング,レッグレイズ,ブリッジ,逆立ち,体幹,腹筋,背中,セット,回数,習慣,初心者,ワークアウト,カリステニクス,プッシュアップ,継続
```

**94/100字。** 名前の『自重』『トレーニング』『記録』『10段』、サブタイトルの
『腕立て』『スクワット』は再掲していない。`懸垂` だけは意図して残した
（キーワード欄の `チンニング` と併せて別表記を拾うため）。
厳密には3字の無駄なので、詰めたければここを削る。
`ダイエット` のような大語は入れていない。このアプリは痩せる機能を持たないので、
流入しても離脱するだけで評価を落とす。

---

## プロモーション用テキスト（170字以内・審査なしで差し替え可）

English:

```
Six bodyweight exercises, ten steps each, from the easiest version to the
hardest. Log your sets and the app tells you when you have earned the next
step. No account, no subscription.
```

日本語:

```
腕立て・スクワット・懸垂・レッグレイズ・ブリッジ・逆立ち腕立ての6種目に、
やさしい形から難しい形まで10段ずつ。セット数を記録すると、次の段へ進める
ときに教えてくれます。アカウントも課金もありません。
```

---

## 説明文

English:

```
A log for bodyweight strength training, built around one question: which step
are you on?

Six exercises — push-up, squat, pull-up, leg raise, bridge and handstand
push-up — each broken into ten steps, from the easiest version of the movement
to the hardest. You record your sets. The app tells you when you have earned
the next step.

That is the whole app. No videos, no coach, no account, no subscription.

■ Three standards for every step
Each step carries a beginner, an intermediate and a progression standard,
written plainly as sets x reps. Meeting the beginner standard means the step is
within reach. Meeting the progression standard means you are ready to move up.

■ Three plans for the week
If you are not sure what to do on which day, pick one of three plans: two days a
week with four exercises, three days with all six, or one exercise a day six days
a week. Each one lays out the whole week — which exercises, in which order, and
which days are rest days. Pick one and the exercise list shows today's share at
the top.

■ You decide when to move up
When a logged set meets the progression standard, a button appears offering the
next step. It is a suggestion, never an automatic promotion — you can also tap
any step in the list to make it your current one, whenever you want.

■ The targets are yours to change
The numbers that ship with the app are a reasonable default, not a rulebook. In
Settings you can edit the sets, reps and seconds of every step of every
exercise, and put any of them back to the default later. Your edits win.

■ Almost no equipment
Most steps need a floor and a wall. Pull-ups need a bar from step 4 and leg
raises from step 6; the app says so on the exercise screen. Everything else
needs nothing.

■ Seconds where seconds make sense
The first three handstand steps are holds, so they are counted in seconds
instead of reps.

■ Your log stays on this iPhone
Your training records are saved on the device and are never sent anywhere. No
account, no sign-in, no ads, no in-app purchases.

Work within your own limits. Bridge and handstand movements load the neck,
wrists and lower back. This app is not a medical device and does not give
medical advice. If you have an injury or a medical condition, or are pregnant,
talk to a doctor before you start.
```

日本語:

```
自重トレーニングの「いま自分は何段目か」だけを記録するアプリです。

腕立て伏せ・スクワット・懸垂・レッグレイズ・ブリッジ・逆立ち腕立て伏せの6種目に、
やさしい形から難しい形まで10段のステップがあります。セット数を記録すると、
次のステップへ進めるようになったときに教えてくれます。

これだけです。動画もコーチもアカウントも課金もありません。

■ 1段につき3つの基準
各ステップに初級・中級・上級の基準が「3セット×30回」の形で書いてあります。
初級に届けばそのステップに取り組める、上級に届けば次へ進める、という目安です。

■ 1週間の組み方を3つ用意
どの種目をどの順で、週に何回やればいいのか決まらない人のために、おすすめのコースを
3つ入れてあります。週2日で4種目、週3日で6種目、週6日で1日1種目。どれも曜日ごとに
やる種目とやる順、休みの日まで1週間ぶん並べてあります。コースを選ぶと、種目の一覧の
先頭に今日やるぶんだけが出ます。

■ 進むかどうかは自分で決める
上級の基準を満たした記録が入ると、「次のステップへ進む」ボタンが出ます。
自動では進みません。一覧のどの段でも、タップすればいつでも現在地にできます。

■ 目標回数は書き換えられる
最初から入っている数字は目安であって、守るべき表ではありません。設定画面で
種目ごと・ステップごとに、セット数・回数・秒数を書き換えられます。書き換えた値が
優先され、あとから元に戻すこともできます。

■ 器具はほとんど要らない
ほとんどの段は床と壁があればできます。懸垂はステップ4から、レッグレイズは
ステップ6から、ぶら下がれる場所が要ります（画面にも書いてあります）。
それ以外は何も要りません。

■ 秒で数える段は秒で数える
逆立ち系の最初の3段は静止して耐える動作なので、回数ではなく秒で記録します。

■ 記録はこのiPhoneのなかだけ
記録は端末内に保存され、どこにも送信しません。アカウント登録もログインも不要で、
広告もApp内課金もありません。

無理のない範囲で行ってください。ブリッジや逆立ちの動作は首・手首・腰に負担が
かかります。本アプリは医療機器ではなく、医学的な助言を行うものでもありません。
けがや持病のある方、妊娠中の方は、始める前に医師にご相談ください。
```

---

## このバージョンの最新情報（1.0）

English:

```
The first version of SixSteps. Six bodyweight exercises, ten steps each, and a
log that tells you when you have earned the next one.
```

日本語:

```
SixSteps（6ステップ）の最初のバージョンです。
6種目それぞれの10段と、次の段へ進めるようになったら教えてくれる記録を
ひととおり入れました。
```

---

## サポートURL / マーケティングURL

```
未定（上の「先に片づける3つ」の3を参照）
```

---

## App Privacy（申告内容）

**収集する。** 匿名の利用状況データを送っているので「Data Not Collected」では申告できない
（2026-12-30に計測を入れた。これで申告すると虚偽になる）。

ASCでの申告内容:

| データ種別 | 用途 | トラッキング | 本人と紐づくか |
|---|---|---|---|
| 識別子 → デバイスID（インストール時の匿名UUID） | 分析 | しない | 紐づかない |
| 使用状況データ → 製品の操作 | 分析 | しない | 紐づかない |
| その他のデータ（アプリのバージョン・端末の言語） | 分析 | しない | 紐づかない |

- **トレーニングの記録そのもの（セットごとの回数・日付）は送っていない。** 送るのは
  イベント名と、どの種目・ステップ・到達段階・どのコースを開いた/選んだかという区分の値だけ
- 広告なし、トラッキングなし（ATTのダイアログも出さない）
- アカウント登録・ログイン・メールアドレスの入力は一切ない
- `PrivacyInfo.xcprivacy` は2026-12-30に実装から書き直し済み（DeviceID・ProductInteraction・
  OtherDataTypes）。**ASCの申告をこの表と食い違わせないこと**

---

## 審査メモ（App Reviewに関する情報）

**2026-12-30に Guideline 2.1（Information Needed）で却下された。** 内容の問題ではなく、
新規アプリに出る情報要求で、Appleが挙げた7項目に答える必要がある。下の本文は
**2〜7に答える形に組み直してあり、2027-01-02にASCへ反映済み**（`notes` は4000字上限。
いま3,997字なので、足すなら同じだけ削る）。

**項目1の「実機で撮った画面録画」だけは埋まっていない。** シミュレータの録画は不可で、
Resolution Centerへの返信に添付する必要がある（APIでは返信できないのでASCの画面から）。
録画はTestFlightのビルド3で撮れる。

```
No sign-in, no accounts, no in-app purchases, no user-generated content.

2. PURPOSE AND TARGET AUDIENCE
SixSteps is a logbook for bodyweight strength training, for people who train at home with little or no equipment and want to know one thing: which step they are on.
Six exercises (pushups, squats, pullups, leg raises, bridges, handstand pushups) are each divided into ten steps, from the easiest version of the movement to the hardest. Each step has three targets (beginner, intermediate, progression) written as sets x reps. The user logs the sets they completed; the app tells them which target they reached and when they have earned the next step.
Problem it solves: beginners training at home do not know when it is safe to move from an easier movement to a harder one, or how to spread the exercises over a week. The app makes both decisions explicit and records the history.

3. SETUP AND HOW TO REACH THE MAIN FEATURES
No login or credentials are required; nothing needs configuring. On first launch:
(1) The Exercises tab lists all six exercises, each starting at step 1.
(2) Tap an exercise -> the current step and its three targets -> "Log a session".
(3) The sheet opens pre-filled with the beginner target. Adjust reps with the steppers, "Add a set" for more, then Save.
(4) If the saved sets meet the progression target, a "Move up to step N" button appears. It is a suggestion; the user taps it to advance. The app never advances automatically.
(5) Tapping any of the ten steps in the list makes it the current step.
(6) The Plans tab offers three weekly plans (2 days a week with four exercises, 3 days with all six, or 1 exercise a day on 6 days). Opening one shows the whole week: which exercises fall on which weekday, in which order, and which days are rest days. "Use this plan" adds a Today section at the top of the Exercises tab showing only what is due today; on a rest day it says so and names the next training day. A plan changes nothing about the steps, targets or current step.
(7) Settings (gear icon, top right) -> an exercise -> a step -> edit the sets/reps/seconds of all three targets, or reset to defaults.
(8) The History tab lists sessions by day; swipe left to delete one.

4. EXTERNAL SERVICES AND TOOLS
None are required for the core functionality. Training records are stored only on the device (UserDefaults) and never transmitted.
The app sends anonymous usage data to a Cloudflare Worker owned by the developer (https://ikigai-proxy.shinya-takayanagi-h4s.workers.dev/event), limited to: event name (app opened, entry saved, advanced a step, rating link tapped, plan opened, plan selected), the exercise / step number / level reached / plan as categorical values, app version, device language, and a random identifier generated at install time. The reps and dates themselves are never sent. No IDFA, no IDFV, no third-party analytics SDK, no ad network, no authentication provider, no payment processor and no AI service are used.

5. REGIONAL DIFFERENCES
None. The app behaves identically in every region. It is localized in Japanese and English only, following the device setting. No content, feature or target value differs by region.

6. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
The app is not a medical device and gives no medical advice; this is stated in the description. It does not use HealthKit and reads or writes no health data, and does not operate in a regulated industry.
All content is written by the developer. The step names (e.g. "Wall Pushups") are common names for bodyweight movements. The target numbers are generated by the app from the difficulty of each step (ExerciseCatalog.standards), and the three weekly plans from rules in the app's own source (CourseKind.schedule). Neither is reproduced from any book, program or third party, and no third-party program name appears anywhere in the app.

7. IN-APP PURCHASE
None. No in-app purchases, no subscriptions, no advertising. Every feature is available from first launch.
```

---

## 期待値（盛らないための記録）

2026-12-30 に iTunes Search API で見た、英語圏の同分野の競合：

| アプリ | 評価 | 件数 |
|---|---|---|
| Thenx: Calisthenics Training | ★4.77 | 12,465 |
| Hybrid Calisthenics | ★4.80 | 3,380 |
| Caliverse - Bodyweight Fitness | ★4.75 | 1,194 |
| CaliQuest | ★4.74 | 348 |
| Movement Athlete | ★4.54 | 304 |

日本語圏も `自重トレーニング` で「自宅ワークアウト」（★4.8／16,401件）級が並ぶ。
SixSteps は**評価0件でこの隣に出る**。検索結果で最初に目に入るのは星なので、
ASO欄を上限まで埋めても、検索からの流入は期待しないほうがいい。
さらに流入全体ではブラウズが検索の5〜20倍あり、**ASOは検索にしか効かない。**

この掲載文で増えるのは、よくてインプレッションまで。
過去にASOの横展開4本でインプレッションは+25〜100%になったが、
**ページ表示もDLも増えなかった実測がある。** 文言を整えたことを成果と数えない。

判定するなら、公開から2週間は触らず、3週目以降の
「インプレッション → ページ表示 → DL」を週単位で analyst に見てもらう。
計測が入っているので、ASCの数字に加えてD1のイベント（`app_open` / `log_saved` /
`step_advanced` / `rate_tapped`）も合わせて見られる。

なお、評価0件の問題にASOは効かない。他の16本と同じく
アプリ内のレビュー導線（`?action=write-review` を直接開く）を入れておくかは、
dev と相談して決める（現状の SixSteps には入っていない）。
