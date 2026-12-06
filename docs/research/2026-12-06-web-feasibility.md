# Webアプリ実現性調査：Life Reset 型アプリへのアップデート

- 調査日：2026-12-06（スプリント0：リサーチ）
- 対象：`gym-system`（Workout Master）を Life Reset 型の自分磨きアプリへ作り替える
- 参考資料：`~/Downloads/life-reset-features.md`

## 前提

| 項目 | 前提 | 根拠 |
|---|---|---|
| 利用者 | 自分ひとり（自分の「人生リセット」のきっかけとして使う） | 本人の回答 |
| 費用 | 0円で運用する（Life Reset を使わない理由が課金のため） | 本人の回答 |
| 端末 | iPhone（※推定。違えば見直し） | Apple HIG 準拠・Apple Health の話題から推定 |
| 形態 | ホーム画面に追加した Web アプリ（PWA） | 下記「ネイティブ化の費用」参照 |
| 構成 | 既存の Next.js 16 + Firebase（Spark＝無料プラン）+ Netlify（Free）を継続 | 既存コード |

### ネイティブアプリ化しない理由（費用）

- iPhone のネイティブアプリを自分の端末で使い続けるには、Apple Developer Program（年額 $99）が必要。
- 無料の Apple ID でも Xcode から自分の iPhone に入れられるが、**7日ごとに Mac から入れ直し**が必要になる。
- 「お金を払いたくない」という目的に合うのは、Web アプリ＋iOS 標準機能（ショートカット等）で補う構成。

---

## 1. 結論（要約）

- Life Reset の機能の **大半は Web アプリで作れる**（クエスト、XP、ストリーク、66日プログラム、タイマー、瞑想、通知など）。
- **Web では作れないもの**は主に「OS に深く入り込む機能」：アプリの強制ブロック、Apple Health の直接読み取り、ホーム画面ウィジェット、バックグラウンド動作。
- そのほとんどは **iOS の「ショートカット」アプリで代替できる**（Health データの自動送信、SNS を開いたときの警告、集中モードの切り替え）。
- **無料枠の制約**も設計に効く：Firebase の写真保存（Cloud Storage）と Cloud Functions は有料プラン必須 → サーバー処理は Netlify Functions、写真は端末内保存で回避する。

---

## 2. Web アプリの限界（すべて）

凡例：✕＝不可能／△＝制限付きで可能

### A. OS との連携

| # | 限界 | 判定 | 影響を受ける Life Reset 機能 | 代替策 |
|---|---|---|---|---|
| A1 | 他のアプリの起動を止められない（Screen Time API はネイティブ専用） | ✕ | スクリーンブロッカー | iOS 標準「スクリーンタイム」の App 使用時間制限を自分で設定し、アプリ側は設定ガイドと「守れたか」の自己申告クエストにする。加えてショートカットの「App を開いたとき」オートメーションで、SNS を開いた瞬間に警告を出す（ソフトブロック） |
| A2 | スクリーンタイム（使用時間）を読み取れない | ✕ | スクリーンタイム分野の自動計測 | 1日1回、iOS 設定の使用時間を手入力（ショートカットにも取得アクションはない） |
| A3 | Apple Health（HealthKit）を読み書きできない | ✕ | Apple Health 連携、睡眠・歩数・運動の自動記録 | ショートカットの「ヘルスケアのサンプルを検索」→「URL の内容を取得（POST）」を毎日決まった時刻に自動実行し、Netlify Function 経由で Firestore に保存 |
| A4 | ホーム画面・ロック画面ウィジェット、Live Activity、Dynamic Island を作れない | ✕ | ホーム画面ウィジェット | アプリアイコンの**バッジ**（残りクエスト数）で代用。どうしても欲しければ無料アプリ Scriptable で JSON を読むウィジェットを作る |
| A5 | Siri から直接操作できない | △ | ― | ショートカットを作れば「Hey Siri、水を記録」→ Web API 呼び出しが可能 |
| A6 | 集中モード（Focus）を直接切り替えられない | △ | 集中タイマー | アプリから `shortcuts://run-shortcut?name=…` を開き、ショートカット側で集中モードを ON にする |

### B. バックグラウンド動作

| # | 限界 | 判定 | 影響 | 代替策 |
|---|---|---|---|---|
| B1 | アプリを閉じる・画面ロックすると JavaScript が止まる | ✕ | 集中タイマー、ワークアウトタイマー、瞑想 | タイマーは「開始時刻と終了予定時刻」から残り時間を計算する方式にする（**既存コードは `setInterval` で1秒ずつ減らす方式なので、裏に回ると止まる・ずれる**）。終了の知らせはサーバーからのプッシュ通知で送る |
| B2 | 端末内で通知を予約できない（Notification Triggers API は廃止） | ✕ | 毎日のリマインド通知 | リマインドはすべてサーバー（Netlify Scheduled Functions）から Web プッシュで送る |
| B3 | バックグラウンド同期（Background Sync / Periodic Sync）非対応 | ✕ | オフライン中の記録の送信 | Firestore のオフライン保存機能を使い、次にアプリを開いたとき自動で同期 |
| B4 | 画面ロック中の音声再生が不安定 | △ | 瞑想ガイド | 瞑想中は画面を点けたままにする（Screen Wake Lock。iOS 18.4 でホーム画面アプリでも修正済み） |

### C. 通知・インストール

| # | 限界 | 判定 | 影響 | 代替策 |
|---|---|---|---|---|
| C1 | 通知はホーム画面に追加した場合のみ（Safari のタブでは不可）。許可のお願いはタップ操作のあとでしか出せない | △ | リマインド通知 | 初回起動時に「ホーム画面に追加」→「通知を許可」の手順画面を用意 |
| C2 | 通知にアクションボタンや画像を付けられない（※1ソースのみ・要実機確認） | △ | 通知から直接「完了」を押す操作 | 通知をタップ → その日のクエスト画面を開く |
| C3 | 「インストールしますか？」のダイアログを出せない | △ | 導入 | 共有メニュー →「ホーム画面に追加」の案内を表示 |

### D. 端末機能

| # | 限界 | 判定 | 影響 | 代替策 |
|---|---|---|---|---|
| D1 | 振動（Vibration API）非対応 | ✕ | 触覚フィードバック | 音と画面の変化で伝える |
| D2 | 歩数をアプリ単体で数え続けられない | ✕ | 運動分野の自動計測 | A3 のショートカット経由で Health の歩数を取得 |
| D3 | Bluetooth・NFC・USB 機器に接続できない | ✕ | （Life Reset には該当機能なし） | ― |

### E. 無料枠による制約（Web の限界ではないが、0円運用で効く）

| # | 制約 | 影響 | 代替策 |
|---|---|---|---|
| E1 | Firebase Cloud Storage は有料プラン（Blaze）必須。無料プランの既存バケットも 2026-02-03 以降は読み書き不可 | 食事写真・体型写真の保存 | 写真は端末内（IndexedDB）にだけ保存。必要なら縮小して Firestore に入れる（1ドキュメント 1MiB まで） |
| E2 | Firebase Cloud Functions は有料プラン必須 | サーバー処理全般 | すでに使っている Netlify の Functions / Scheduled Functions を使う |
| E3 | Netlify Free は月 300 クレジット。超えると月末までサイト停止 | 毎分動くスケジュール処理 | 実行間隔を必要最小限に（例：リマインドは決まった時刻のみ）。消費量は実測で確認 |
| E4 | AI（画像からのカロリー推定、要約）は外部 API が必要。Gemini API の無料枠は使えるが、**入力（写真含む）が Google の品質改善に使われ、人が読む可能性がある** | AI カロリートラッカー、本の要約 | 手入力＋公開データ（文部科学省「日本食品標準成分表」）を基本にし、AI は任意の追加機能にする |

---

## 3. 実装可能な機能と実装方法

判定：○＝Web で問題なく作れる／△＝代替手段で作れる／✕＝作れない

### 3-1. パーソナライズ＆プログラム設計

| 機能 | 判定 | 実装方法 |
|---|---|---|
| パーソナライズ診断 | ○ | 質問フォーム（分野ごとに数問）→ ルールで分野別スコアを計算 → Firestore に保存。AI は不要 |
| 習慣インサイト | ○ | 分野ごとの解説文を自前で用意し、診断スコアに応じて出し分け |
| 66日プログラム自動生成 | ○ | 「分野 × 週」のタスクテンプレートを JSON で持ち、診断スコアから選んで66日分の予定を生成 |
| 段階的な難易度アップ | ○ | テンプレートに週ごとの目標値を持たせる（例：水分 1.5L → 2L → 2.5L） |
| 目標・クエストのカスタマイズ | ○ | 既存の「マスター設定」（並べ替え・追加・削除）の仕組みを流用 |
| 延長・再スタート | ○ | プログラムに期間（66/99/120/150日）を持たせ、完走時に延長か再スタートを選ぶ |

### 3-2. デイリータスク・習慣トラッキング

| 機能 | 判定 | 実装方法 |
|---|---|---|
| デイリークエスト＆チェックイン | ○ | 日付ごとのドキュメント（`users/{uid}/days/{YYYY-MM-DD}`）にクエストと完了状態を保存 |
| 毎日のリマインド通知 | △ | Web プッシュ（VAPID 鍵）＋ Netlify Scheduled Function ＋ Firestore に購読情報を保存。iOS 18.4 以降は Service Worker 不要の Declarative Web Push も使える。前提は C1 |
| 進捗チェック＆プログラム調整 | ○ | 週ごとの振り返り画面で達成率を表示し、翌週の難易度を「据え置き / 上げる」から選ぶ |
| Apple Health 連携 | △ | A3 のショートカット方式。毎日決まった時刻に、歩数・睡眠・運動・マインドフル時間を Netlify Function へ POST（ユーザー固有のトークンで認証）。**画面ロック中に確実に動くかは要実機検証** |

### 3-3. ゲーミフィケーション

| 機能 | 判定 | 実装方法 |
|---|---|---|
| XP・レベルアップ | ○ | クエスト完了時に XP を加算。レベルの必要 XP は定数表で管理 |
| ストリーク | ○ | 既存機能を作り直す（**今の実装は日を空けても数が途切れない**。最終達成日が昨日でなければリセットする判定が必要） |
| モンスター討伐・実績・報酬 | ○ | 技術的には可能。ただし UI は Apple HIG 優先のため、演出の強さはデザイン検討で決める（例：週目標を「ボス」、進捗を HP バーとして控えめに表現） |
| ハードモード | ○ | 技術的には可能。罰の内容は後日検討 |

### 3-4. ミニツール

| ツール | 判定 | 実装方法 |
|---|---|---|
| スクリーンブロッカー | ✕（代替は△） | 本物のブロックは不可。A1 の代替（スクリーンタイム設定ガイド＋ソフトブロック＋自己申告） |
| 集中タイマー／ポモドーロ | ○ | 既存のワークアウトタイマーを流用。時刻ベースの計算（B1）、作業中は画面点灯（Wake Lock）、終了通知はサーバーから。集中モード連携は A6 |
| AI カロリートラッカー | △ | 撮影はカメラ入力で可能。推定は「手入力＋日本食品標準成分表」を基本、Gemini 無料枠は任意（E4 のプライバシー注意） |
| 瞑想ガイド | ○ | 呼吸のリズム表示＋鐘の音（Web Audio API）＋音声ガイド（Web Speech API の読み上げ。日本語対応）。画面点灯前提（B4） |
| 本の要約 | △ | 他人が書いた要約の転載は著作権上 NG。「自分の読書メモ」機能にするか、AI で生成（任意） |
| 進捗チェックイン（振り返り） | ○ | 1日の終わりに気分・一言メモを記録 |
| （既存）ワークアウト | ○ | 今のワークアウト機能を「運動」分野のツールとして残す |

※ 資料には「計7種類」とあるが、上記以外の1種は資料・調査では特定できなかった。

### 3-5. モチベーション・ソーシャル・UI

| 機能 | 判定 | 実装方法 |
|---|---|---|
| モチベーションカード | ○ | 名言・ヒントのデータを自前で用意し、日替わり表示（出典を明記） |
| ホーム画面ウィジェット | ✕（代替は△） | アイコンバッジ（Badging API、通知許可が必要）で残りクエスト数を表示 |
| フレンドチャレンジ・コミュニティ共有 | ○ | 技術的には Firestore で可能。ただし自分専用アプリのため優先度は低い |
| 卒業エンドロール | ○ | 66日の記録を振り返る画面。動きは `prefers-reduced-motion` を尊重し、減らす設定のときは静止した一覧で表示 |

---

## 4. 推奨構成（0円）

```
iPhone
 ├─ ホーム画面の Web アプリ（Next.js 16 / PWA：manifest + Service Worker）
 │    ├─ Firebase Auth（Google ログイン：既存）
 │    └─ Firestore（オフライン保存を有効化）
 └─ ショートカット.app
      ├─ 毎朝/毎晩：Health の歩数・睡眠などを POST ─┐
      ├─ SNS を開いたとき：警告（ソフトブロック）       │
      └─ 集中モード ON/OFF（アプリから呼び出し）        │
                                                        ▼
Netlify（Free）
 ├─ ホスティング（既存）
 ├─ Functions：Health 受け口、プッシュ送信
 └─ Scheduled Functions：リマインド通知
```

## 5. 既存コードで見つかった、作り替え時に直すべき点

| 場所 | 問題 |
|---|---|
| `src/lib/firebaseOps.js` `updateStreak` | 日を空けてもストリークが途切れない |
| `src/hooks/useWorkout.js` | タイマーが `setInterval` 減算方式。アプリが裏に回ると止まる・ずれる |
| `src/app/page.js` ほか | 日付を `toLocaleDateString('ja-JP')`（例 `2026/12/6`）の文字列で保存しており、日付の比較・並べ替えに弱い |
| 全体 | `alert()` で結果を通知している（HIG に沿ったフィードバックに置き換え） |
| 全体 | 色の直書き・絵文字アイコン・発光アニメーションが CLAUDE.md のデザイン指針に反する |
| リポジトリ | git 管理されていない。スプリントで進めるなら最初に初期化したい |

## 6. 実機で確かめる必要があること

1. ショートカットの Health 自動送信が、画面ロック中でも毎日確実に動くか
2. 通知にアクションボタンが付けられないのは本当か
3. Netlify Free のクレジットが、想定するスケジュール実行で足りるか
4. `shortcuts://` URL をホーム画面の Web アプリから開けるか
5. SNS を開いたときのオートメーションから、本アプリへ戻せるか

---

## 出典

- [Do Progressive Web Apps Work on iOS? The Complete Guide for 2026（MobiLoud）](https://www.mobiloud.com/blog/progressive-web-apps-ios/)
- [iOS PWA Limitations in 2026（TapPWA）](https://tappwa.com/blog/ios-pwa-limitations-2026)
- [Web Push on iOS & Safari: Requirements, Limits, Debugging](https://progressivewebapps.com/background/ios-web-push/)
- [PWA on iPhone: What Works and What Doesn't (2026)](https://www.wavxsolutions.in/blog/pwa-on-ios-what-works)
- [WebKit: Meet Declarative Web Push](https://webkit.org/?p=16535)
- [WebKit Features in Safari 18.4](https://webkit.org/?p=16574)
- [Web Push for Web Apps on iOS and iPadOS（WebKit）](https://webkit.org/?p=13878)
- [Safari 18.4 Release Notes（Wake Lock 修正）](https://developer.apple.com/documentation/safari-release-notes/safari-18_4-release-notes.md)
- [WebKit Bug 254545: Wake Lock API does not work in Home Screen Web Apps](https://bugs.webkit.org/show_bug.cgi?id=254545)
- [Apple: ショートカットで API にリクエストする](https://support.apple.com/guide/shortcuts/apd58d46713f/ios)
- [Apple Community: get URL not working as expected in personal automation](https://discussions-jp-prz.apple.com/thread/256003716)
- [Firebase: Storage changes announced Sept 2024 FAQ](https://firebase.google.com/docs/storage/faqs-storage-changes-announced-sept-2024)
- [Firebase pricing plans](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans)
- [Netlify: Credit-based pricing plans](https://docs.netlify.com/manage/accounts-and-billing/billing/billing-for-credit-based-plans/credit-based-pricing-plans/)
- [Netlify: How credits work](https://docs.netlify.com/manage/accounts-and-billing/billing/billing-for-credit-based-plans/how-credits-work/)
- [Gemini API Additional Terms of Service](https://ai.google.dev/gemini-api/terms)
- [Gemini API Rate limits](https://ai.google.dev/gemini-api/docs/rate-limits)
