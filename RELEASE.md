# SixSteps リリース手順

**ASCでアプリレコードを作ったところから。** 作成はAPIではできない
（`POST /v1/apps` がCREATE非対応）ので、そこだけ画面で行う。

| 項目 | 値 |
|---|---|
| バンドルID | `com.PandaGiken.SixSteps`（Developer Portal登録済み、id `9QVNGJGG7C`） |
| SKU | `SIXSTEPS-001` |
| 主要言語 | 日本語 |
| カテゴリ | ヘルスケア/フィットネス |
| 価格 | 無料（App内課金なし・広告なし） |

```bash
S=~/Develop/.claude/skills/app-revenue-check/scripts
PY=~/.appstoreconnect/venv/bin/python
APP=<ASCで作ったApp Store ID(数字)>
```

## 1. App Store ID をアプリに埋める

`SixSteps/Services/Analytics.swift` の `ReviewPrompt.appStoreID` に数字のIDを入れる。
**空のままだとレビューリンクが開かず、OS標準ダイアログへのフォールバックで終わる。**
埋めてからビルドすること。

## 2. Xcode Cloud でビルド

手元のMac（macOS 12 / Xcode 14.2）からは提出できない。**ビルドは Xcode Cloud**。
初回だけ製品の作成がXcodeのUIからになる。

```bash
open ~/Develop/SixSteps/SixSteps.xcodeproj
```

Product → Xcode Cloud → Create Workflow。リポジトリは `st-hdx/SixSteps`（main）。
会費に月25時間含まれ、停止中のGitHub Actionsとは別勘定。

## 3. メタデータを入れる

文言は `docs/app-store-listing.md` にある（日英）。**ASCの入力はロケールごとなので、
日本語と英語の両方に同じURLを入れること。** 後からロケールを足すとURL欄が空のまま残る。

| 欄 | 値 |
|---|---|
| サポートURL | `https://st-hdx.github.io/BloomJournal/sixsteps-support.html` |
| プライバシーポリシーURL | `https://st-hdx.github.io/BloomJournal/sixsteps-privacy.html` |

**App Privacy は「収集する」で申告する。** 匿名の計測を入れてあるので
「Data Not Collected」は虚偽になる。申告内容の表は `docs/app-store-listing.md` の
「App Privacy」にある（デバイスID・製品の操作・その他のデータ、いずれも分析目的・
トラッキングなし・個人と紐付けない）。

新規アプリは、既存アプリの更新では出てこない設問が未設定のまま残る。**提出前に全部見る。**

- 価格（無料）と配信地域（全世界）
- 年齢制限の設問一式
- コンテンツ配信権、中国本土での配信
- 輸出コンプライアンス（`ITSAppUsesNonExemptEncryption` は Info.plist で `false` 済み）
- 著作権表記

## 4. スクリーンショットを入れる

必須は中型ディスプレイ（1179×2556）。6.9インチ（1290×2796）は任意だが用意してある。
**5枚ある**（01一覧・02種目・03記録・04履歴・05コース）。並びはファイル名の番号で決まるので、
コースの絵を前に出したければ番号を振り直す。

```bash
$PY $S/asc_screenshots.py --app $APP                      # 今の枚数と並びを見る
$PY $S/asc_screenshots.py --app $APP --locale ja --replace 1 --file Screenshots/ja/01-list.png
```

**アップロードは追記なので、差し替えるときは先に全部消す。** 枚数の確認は画面でなくAPIで。
撮り直しは README の「ストア用スクリーンショット」を参照。

## 5. 審査に出す

**1.0は2026-12-30に Guideline 2.1（Information Needed）で却下されている。**
審査メモ（`docs/app-store-listing.md` の「審査メモ」）はAppleの7項目に答える形に
直してASCへ反映済み。**残っているのは項目1の「実機で撮った画面録画」だけ**で、
Resolution Centerへの返信に添付する（APIでは返信できない。ASCの画面から）。


```bash
$PY $S/asc_submit.py --app $APP --status
$PY $S/asc_submit.py --app $APP --version 1.0 --build <n> --dry-run
$PY $S/asc_submit.py --app $APP --version 1.0 --build <n> --ja "..." --en "..."
```

却下されたら、**同じ提出物を出し直しても通らない。取り下げて新規に作り直す。**

### 情報要求（Guideline 2.1）で却下されたときの戻し方

2027-01-02に一度通した手順。**APIからは出せない。**

1. Resolution Centerに返信する（ASCの画面から。**APIに返信の口は無い**）。
   却下の本文は `no_reply@email.apple.com` のメールにも全文来ている。
   実機で撮った画面録画の添付を求められるので、起動からの通常フローを撮る
2. `asc_submit.py` で出そうとすると **409 `is not in valid state`** で弾かれる。
   未解決の提出にバージョンが紐付いているあいだは、APIから審査に出せない
3. 正しい順番は画面側:
   - バージョンのページ右上 **「審査内容を更新」** → 提出項目が
     `却下済み` から `審査準備完了` に変わる
   - 提出のページの **「App Reviewに再提出」**（それまでは押せない）
4. `appStoreState` が `WAITING_FOR_REVIEW` になったことをAPIで確かめる

## 6. TestFlight（審査を待たずに自分の端末へ）

内部テスターは審査不要。ビルドがASCに届いていても、**内部グループが無いと配信されない。**
グループ作成とテスター登録はAPIでできる。

**グループがあっても、ビルドごとにグループへ紐付けないと端末に降りてこない。**
`buildBetaDetail` が `READY_FOR_BETA_TESTING` でも、これだけでは配信対象にならない
（2027-01-02に踏んだ。ビルド2と3を上げたのに、グループに付いていたのは1のままで、
端末には古いビルドが入ったままだった。アプリにバージョン表示が無いので画面からは気づけない）。

```python
# 紐付け先の確認: GET /v1/betaGroups/{gid}/builds   ← 配信中のビルドが出る
# 紐付け:         POST /v1/betaGroups/{gid}/relationships/builds
#                 {"data": [{"type": "builds", "id": "<build id>"}]}   → 204
```

**アップロード後は必ず `GET /v1/betaGroups/{gid}/builds` を見ること。**
`/v1/builds/{id}/betaGroups` は GET_RELATED が禁止で読めないので、グループ側から引く。

## 7. 公開後

1. `app-revenue-check/SKILL.md` の対象アプリ表
2. `check_iap_state.py` の `APPS`
3. `check_funnel.py` の `APPS`（第3要素は `sixsteps`）

**この3箇所を揃える。** 足し忘れると、そのアプリがレポートから丸ごと消える。
計測の着地は公開ビルドのアップロード日と突き合わせてから読むこと。
効果判定は公開から2週間空ける。
