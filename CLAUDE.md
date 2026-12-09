@AGENTS.md
## UI方針
- 基準:Apple HIGの思想(明快さ・控えめさ・一貫性)をWebに翻訳したもの
- 利用者・用途:開発者本人が、自分の生活を66日で立て直すために毎日使う iPhone アプリ(Web 版は iOS 版の完成まで併用する)

## デザインルール
- 色:`styles/tokens.css` のセマンティックトークンのみ使用。直書き禁止
- アクセントは1色。グラデーション・装飾目的の色は禁止
- ボタン:`components/ui/button.tsx` の4種(filled/tinted/plain/destructive)のみ
- 1画面にfilledボタンは原則1つ
- 影での階層表現は禁止。背景色と区切り線で表現する
- アニメーション:`styles/motion.css` の3段階の時間とイージングのみ。
  状態変化・遷移・フィードバック以外では動かさない
- `prefers-reduced-motion` を必ず尊重する
- 絵文字をアイコンに使わない。アイコンはSF Symbols風の線画セットに統一

## UI作業の完了条件
- 空・読み込み中・エラー・長文の各状態を確認した
- ライト/ダーク両方で確認した
- スクリーンショットで確認した(Playwright)
- `components/ui/` に無い見た目を新規に作っていない

## 参考実装
- 画面の手本:`app/(app)/example/page.tsx`
- コピーのトーン:`docs/copy-guide.md`

## iOS アプリ(ios/)
上の Web 向けの節は Web 版(`src/`)を残す間はそのまま使う。`ios/` 以下ではこの節に従う。

### UI ルール
- Apple HIG を最優先。色はシステムカラーとアクセントカラー1色だけ。グラデーション・影は禁止
- アイコンは SF Symbols のみ。絵文字は使わない
- 1画面に強調ボタン(`.borderedProminent`)は原則1つ
- Dynamic Type・ライト/ダーク・「視差効果を減らす」(Reduce Motion)に対応する
- 画面の文言は日本語

### コードの置き場所
- 画面に依存しない計算と状態遷移は `ios/RawStoneKit` に置き、Swift Testing でテストする
- 保存は SwiftData(`ios/RawStone/Persistence`)。データは端末の中だけ。通信・ログインはしない
- `.xcodeproj` は `ios/project.yml` から XcodeGen で生成する(コミットしない)
- チーム ID は `ios/Config/Signing.xcconfig`(git 管理外)にだけ書く

### テスト
- `swift test --package-path ios/RawStoneKit`
- `cd ios && xcodegen generate && xcodebuild test -project RawStone.xcodeproj -scheme RawStone -destination "platform=iOS Simulator,name=iPhone 17"`

### UI 作業の完了条件
- 空・長文・エラーの各状態を確認した
- ライト/ダーク両方で確認した
- 文字サイズ最大(アクセシビリティサイズ)で崩れないことを確認した
- 以上をシミュレーターのスクリーンショットで確認した
