import Foundation

/// 種目の計測方法。回数で数えるか、時間（秒）で数えるか。
public enum ExerciseKind: String, Codable, Sendable {
    case reps
    case time
}

/// 1つの種目。`goal` は回数型なら回数、時間型なら秒数。
public struct Exercise: Identifiable, Hashable, Codable, Sendable {
    public var id: UUID
    public var name: String
    public var kind: ExerciseKind
    public var goal: Int
    public var restSeconds: Int
    public var tips: String

    public init(
        id: UUID = UUID(),
        name: String,
        kind: ExerciseKind,
        goal: Int,
        restSeconds: Int,
        tips: String = ""
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.goal = goal
        self.restSeconds = restSeconds
        self.tips = tips
    }

    /// 編集画面の「種目を追加」で足す種目。Web 版と同じ初期値。
    public static func newDraft() -> Exercise {
        Exercise(name: "新規種目", kind: .reps, goal: 10, restSeconds: 30)
    }

    /// 編集画面からの入力を安全な値に直したもの。
    public func sanitized() -> Exercise {
        var copy = self
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.name = trimmed.isEmpty ? "名称未設定" : trimmed
        copy.goal = max(goal, 1)
        copy.restSeconds = max(restSeconds, 0)
        return copy
    }
}

/// ワークアウトのメニュー種別。`allCases` の順は編集画面のタブの順。
public enum RoutineKey: String, Codable, CaseIterable, Sendable {
    case upper
    case lower
    case hiit
    case recovery

    public var label: String {
        switch self {
        case .upper: "上半身 A"
        case .lower: "下半身 B"
        case .hiit: "HIIT"
        case .recovery: "リカバリー"
        }
    }

    public var target: String {
        switch self {
        case .upper: "胸・肩・腕"
        case .lower: "脚・臀部"
        case .hiit: "心肺機能"
        case .recovery: "回復・調整"
        }
    }
}
