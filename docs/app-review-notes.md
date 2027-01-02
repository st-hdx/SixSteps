# Guideline 2.1 却下への対応（1.0）— 解消済み

2026-12-30 に **Guideline 2.1 - Information Needed - New App Submission** で却下された。
指摘は不具合ではなく**情報不足**で、Appleは7項目の回答と**実機での画面収録**を求めていた。

**2027-01-02 に解消し、審査待ちに戻した。**

## 結果

| | |
|---|---|
| Resolution Center への返信 | 2027-01-02 11:20 送信（本文3,768字） |
| 添付 | `SixSteps-1.0-build3-screen-recording.mp4`（56秒、実機） |
| 再提出 | 2027-01-02 11:22 |
| 提出物 `ff842558` | `UNRESOLVED_ISSUES` → **`WAITING_FOR_REVIEW`** |
| バージョン 1.0 | **`WAITING_FOR_REVIEW`**、build 3 |

7項目（目的と対象、到達手順、外部サービス、地域差、規制業種・保護素材、App内課金）は
返信の本文と、ASCの「App Reviewに関する情報」メモ欄（3,997字）の両方に入っている。
**メモ欄は書き直さないこと。** 日本語版の原文は `app-store-listing.md` の「審査メモ」にある。

## 提出物の中身（ビルドと説明が一致していることを確認済み）

- **build 3** = CI run `53218297235`、branch `courses`、sha `3dc8a68`（おすすめのコース）
- ASCのメモ欄が `CourseKind.schedule` と「three weekly plans」に言及 → build 3 と整合
- スクリーンショットは日英 × 6.7/6.1 の4セット、各5枚（`05-course.png` 入り）
- `courses` と `develop` は main にマージ後に削除済み。**SixSteps は main 1本**

## 学んだこと

**「却下されたら取り下げて作り直す」は、情報要求の却下には当てはまらなかった。**
取り下げずに同じ提出物のまま復帰できる。手順は `../RELEASE.md` の
「情報要求（Guideline 2.1）で却下されたときの戻し方」にある（要点は、画面右上の
**「審査内容を更新」**を先に押すこと。これで「App Reviewに再提出」が有効になる）。

**APIからは出せない。** `asc_submit.py` は 409 `is not in valid state` で弾かれ、
Resolution Center への返信もAPIに口が無い。どちらもASCの画面からになる。

**画面収録は未購入・素の状態の端末で撮ること。** つみきでは収録に使った実機が
TestFlightで既にIAPを購入済みで、購入画面が映らず補足説明が要った。
SixSteps は課金が無いので該当しないが、次に新規アプリを出すときに効く。
