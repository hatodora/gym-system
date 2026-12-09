import Foundation

public enum WorkoutMath {
    /// 予想時間（分）。Web 版 `SetupScreen.js` と同じ式。
    /// 回数型は1回3秒、時間型は目標秒数とし、1セット・1種目ごとに60秒を足す。
    public static func estimatedMinutes(exercises: [Exercise], sets: Int) -> Int {
        let base = exercises.reduce(0) { sum, exercise in
            sum + (exercise.kind == .time ? exercise.goal : exercise.goal * 3)
        }
        let totalSeconds = base * sets + sets * exercises.count * 60
        return Int((Double(totalSeconds) / 60).rounded(.up))
    }
}
