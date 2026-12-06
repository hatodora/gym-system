// --- CONSTANTS ---
// Exact copy of original SCHEDULE, DEFAULT_PRESETS, DEFAULT_SETS

export const SCHEDULE = [
  { key: 'recovery', label: 'リカバリー', color: 'var(--aw-yellow)' },
  { key: 'upper',    label: '上半身 A',   color: 'var(--aw-blue)' },
  { key: 'lower',    label: '下半身 B',   color: 'var(--aw-red)' },
  { key: 'recovery', label: 'リカバリー', color: 'var(--aw-yellow)' },
  { key: 'upper',    label: '上半身 A',   color: 'var(--aw-blue)' },
  { key: 'lower',    label: '下半身 B',   color: 'var(--aw-red)' },
  { key: 'hiit',     label: 'HIIT',       color: 'var(--aw-green)' }
];

export const DEFAULT_PRESETS = {
  upper: [
    { name: 'デクライン・プッシュアップ', type: 'reps', goal: 15, rest: 60, tips: '鎖骨が床につくイメージで深く。' },
    { name: 'ワイド・プッシュアップ', type: 'reps', goal: 15, rest: 60, tips: '手幅広め。上げ切る手前で止める。' },
    { name: 'ディップス (椅子)', type: 'reps', goal: 10, rest: 60, tips: '前傾姿勢キープ。' },
    { name: 'ドアフレーム・ロウ', type: 'reps', goal: 15, rest: 60, tips: '肩甲骨を寄せる意識。' },
    { name: '腹筋サーキット', type: 'reps', goal: 20, rest: 60, tips: '反動を使わず筋肉の収縮で。' }
  ],
  lower: [
    { name: 'ブルガリアン・スクワット', type: 'reps', goal: 15, rest: 90, tips: '片足ずつ。じっくり沈む。' },
    { name: 'カーフレイズ', type: 'reps', goal: 30, rest: 60, tips: 'カカトを床スレスレまで。' },
    { name: 'ランジ・ジャンプ', type: 'reps', goal: 20, rest: 90, tips: '爆発的スピード。' }
  ],
  hiit: [
    { name: 'バーピー・ジャンプ', type: 'reps', goal: 15, rest: 0, tips: '全力 (Max Speed)。' },
    { name: 'マウンテン・クライマー', type: 'time', goal: 30, rest: 0, tips: '足を素早く入れ替える。' },
    { name: 'ジャンプ・スクワット', type: 'reps', goal: 15, rest: 0, tips: '全力。' },
    { name: 'プランク・プッシュアップ', type: 'reps', goal: 10, rest: 60, tips: '速く正確に。' }
  ],
  recovery: [
    { name: '動的ストレッチ', type: 'time', goal: 300, rest: 0, tips: 'YouTube活用。' },
    { name: '3点プランク', type: 'time', goal: 60, rest: 0, tips: '腰が反らないように。' }
  ]
};

export const DEFAULT_SETS = { upper: 3, lower: 3, hiit: 5, recovery: 1 };
