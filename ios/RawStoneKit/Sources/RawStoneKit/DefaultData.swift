import Foundation

/// 初回起動時の初期データ。Web 版 `src/data/constants.js` の移植。
public enum DefaultData {
    /// 曜日ごとのメニュー。添字 0 が日曜。
    public static let weeklySchedule: [RoutineKey] = [
        .recovery, .upper, .lower, .recovery, .upper, .lower, .hiit,
    ]

    public static func routineKey(for date: Date, calendar: Calendar = .current) -> RoutineKey {
        weeklySchedule[calendar.component(.weekday, from: date) - 1]
    }

    public static func exercises(for key: RoutineKey) -> [Exercise] {
        switch key {
        case .upper:
            [
                Exercise(name: "デクライン・プッシュアップ", kind: .reps, goal: 15, restSeconds: 60, tips: "鎖骨が床につくイメージで深く。"),
                Exercise(name: "ワイド・プッシュアップ", kind: .reps, goal: 15, restSeconds: 60, tips: "手幅広め。上げ切る手前で止める。"),
                Exercise(name: "ディップス (椅子)", kind: .reps, goal: 10, restSeconds: 60, tips: "前傾姿勢キープ。"),
                Exercise(name: "ドアフレーム・ロウ", kind: .reps, goal: 15, restSeconds: 60, tips: "肩甲骨を寄せる意識。"),
                Exercise(name: "腹筋サーキット", kind: .reps, goal: 20, restSeconds: 60, tips: "反動を使わず筋肉の収縮で。"),
            ]
        case .lower:
            [
                Exercise(name: "ブルガリアン・スクワット", kind: .reps, goal: 15, restSeconds: 90, tips: "片足ずつ。じっくり沈む。"),
                Exercise(name: "カーフレイズ", kind: .reps, goal: 30, restSeconds: 60, tips: "カカトを床スレスレまで。"),
                Exercise(name: "ランジ・ジャンプ", kind: .reps, goal: 20, restSeconds: 90, tips: "爆発的スピード。"),
            ]
        case .hiit:
            [
                Exercise(name: "バーピー・ジャンプ", kind: .reps, goal: 15, restSeconds: 0, tips: "全力 (Max Speed)。"),
                Exercise(name: "マウンテン・クライマー", kind: .time, goal: 30, restSeconds: 0, tips: "足を素早く入れ替える。"),
                Exercise(name: "ジャンプ・スクワット", kind: .reps, goal: 15, restSeconds: 0, tips: "全力。"),
                Exercise(name: "プランク・プッシュアップ", kind: .reps, goal: 10, restSeconds: 60, tips: "速く正確に。"),
            ]
        case .recovery:
            [
                Exercise(name: "動的ストレッチ", kind: .time, goal: 300, restSeconds: 0, tips: "YouTube活用。"),
                Exercise(name: "3点プランク", kind: .time, goal: 60, restSeconds: 0, tips: "腰が反らないように。"),
            ]
        }
    }

    public static func defaultSets(for key: RoutineKey) -> Int {
        switch key {
        case .upper: 3
        case .lower: 3
        case .hiit: 5
        case .recovery: 1
        }
    }
}
