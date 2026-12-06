@AGENTS.md
## UI方針
- 基準:Apple HIGの思想(明快さ・控えめさ・一貫性)をWebに翻訳したもの
- 利用者・用途:(ここに1〜2文。誰が、どんな場面で使うか)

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
