import Foundation

/// 終えた1セット分の記録。実績値は目標値と同じ（Web 版と同じ扱い）。
public struct CompletedStep: Codable, Hashable, Sendable {
    public var name: String
    public var set: Int
    public var value: Int
    public var kind: ExerciseKind

    public init(name: String, set: Int, value: Int, kind: ExerciseKind) {
        self.name = name
        self.set = set
        self.value = value
        self.kind = kind
    }
}

/// 種目・セット・休憩の進行。Web 版 `src/hooks/useWorkout.js` の移植。
///
/// 時刻は呼び出し側から渡す。画面の更新が止まっていても、
/// 次に `tick(at:)` を呼んだ時点の時刻で正しい状態に進む。
public struct WorkoutEngine: Sendable {
    public enum Phase: Equatable, Sendable {
        case active
        case resting
        case finished
    }

    public enum StartError: Error, Equatable {
        case emptyMenu
    }

    public enum TickEvent: Equatable, Sendable {
        case none
        /// 時間型の種目のタイマーが0になった。自動では次へ進まない。
        case stepTimerEnded
        /// 休憩が終わり、次へ進んだ。
        case restEnded
    }

    public let exercises: [Exercise]
    public let totalSets: Int

    public private(set) var phase: Phase = .active
    /// 今の種目の位置。休憩中は、直前に終えた種目の位置のまま。
    public private(set) var stepIndex = 0
    /// 今のセット。1始まり。
    public private(set) var currentSet = 1
    /// 時間型の種目のときだけある。その種目に入るたびに作り直す。
    public private(set) var stepTimer: CountdownTimer?
    /// 休憩中だけある。
    public private(set) var restTimer: CountdownTimer?
    public private(set) var completed: [CompletedStep] = []

    public init(exercises: [Exercise], totalSets: Int) throws(StartError) {
        guard !exercises.isEmpty else { throw .emptyMenu }
        self.exercises = exercises
        self.totalSets = min(max(totalSets, 1), 5)
        enterStep(at: 0)
    }

    public var currentExercise: Exercise? {
        phase == .finished ? nil : exercises[stepIndex]
    }

    private var hasNextStepInSet: Bool { stepIndex < exercises.count - 1 }
    private var hasNextSet: Bool { currentSet < totalSets }

    /// 種目画面の「次」の表示。
    public var nextLabel: String {
        if hasNextStepInSet { return exercises[stepIndex + 1].name }
        return hasNextSet ? "次のセットへ" : "完了"
    }

    /// 休憩画面の「次」の表示。
    public var restNextLabel: String {
        if hasNextStepInSet { return exercises[stepIndex + 1].name }
        return hasNextSet ? exercises[0].name : "完了"
    }

    /// 時間型の種目のタイマーを動かす／止める。
    public mutating func toggleStepTimer(at date: Date) {
        guard phase == .active, var timer = stepTimer, !timer.isFinished(at: date) else { return }
        if timer.isRunning {
            timer.pause(at: date)
        } else {
            timer.start(at: date)
        }
        stepTimer = timer
    }

    /// 「完了」を押したとき。記録を残し、休憩か次の種目へ。
    public mutating func finishCurrentStep(at date: Date) {
        guard phase == .active else { return }
        let exercise = exercises[stepIndex]
        stepTimer = nil
        completed.append(CompletedStep(
            name: exercise.name, set: currentSet, value: exercise.goal, kind: exercise.kind
        ))

        let isVeryLast = !hasNextStepInSet && !hasNextSet
        if exercise.restSeconds > 0 && !isVeryLast {
            var rest = CountdownTimer(duration: TimeInterval(exercise.restSeconds))
            rest.start(at: date)
            restTimer = rest
            phase = .resting
        } else {
            advance()
        }
    }

    /// 休憩を延ばす。
    public mutating func addRest(seconds: Int) {
        guard phase == .resting else { return }
        restTimer?.extend(by: TimeInterval(seconds))
    }

    /// 休憩を飛ばして次へ。
    public mutating func skipRest() {
        guard phase == .resting else { return }
        advance()
    }

    /// 画面の更新ごと、またはアプリに戻ったときに呼ぶ。
    /// 何時間たっていても、進むのは1つだけ。
    public mutating func tick(at date: Date) -> TickEvent {
        switch phase {
        case .resting:
            guard let rest = restTimer, rest.isFinished(at: date) else { return .none }
            advance()
            return .restEnded
        case .active:
            guard var timer = stepTimer, timer.isRunning, timer.isFinished(at: date) else { return .none }
            timer.pause(at: date)
            stepTimer = timer
            return .stepTimerEnded
        case .finished:
            return .none
        }
    }

    /// 次の種目、次のセットの最初の種目、または終了へ進む。
    private mutating func advance() {
        restTimer = nil
        if hasNextStepInSet {
            enterStep(at: stepIndex + 1)
        } else if hasNextSet {
            currentSet += 1
            enterStep(at: 0)
        } else {
            stepTimer = nil
            phase = .finished
        }
    }

    private mutating func enterStep(at index: Int) {
        stepIndex = index
        phase = .active
        let exercise = exercises[index]
        stepTimer = exercise.kind == .time
            ? CountdownTimer(duration: TimeInterval(exercise.goal))
            : nil
    }
}
