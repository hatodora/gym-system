import Foundation

/// 時刻を基準に残り時間を計算するカウントダウン。
///
/// 1秒ごとに数を減らすのではなく、「止めるまでに経過した秒数の合計」と
/// 「動かし始めた時刻」だけを持つ。アプリが裏に回ったり画面ロックされたりして
/// 更新が止まっていても、戻ったときの残り時間は正しく出る。
public struct CountdownTimer: Equatable, Sendable {
    /// 延長を含めた合計の長さ（秒）。
    public private(set) var duration: TimeInterval
    /// 作ったときの長さ（秒）。延長しても変わらない。
    public let initialDuration: TimeInterval

    /// これまでに止めた区間で経過した秒数の合計。
    private var elapsedBeforeStart: TimeInterval = 0
    /// 動いている区間の開始時刻。止まっているときは `nil`。
    private var startedAt: Date?

    public var isRunning: Bool { startedAt != nil }

    /// 止まった状態で作る。
    public init(duration: TimeInterval) {
        let safe = max(duration, 0)
        self.duration = safe
        self.initialDuration = safe
    }

    /// 動かし始める。すでに動いているときは何もしない。
    public mutating func start(at date: Date) {
        guard startedAt == nil else { return }
        startedAt = date
    }

    /// 止める。止まっているときは何もしない。
    public mutating func pause(at date: Date) {
        guard let startedAt else { return }
        elapsedBeforeStart += max(date.timeIntervalSince(startedAt), 0)
        self.startedAt = nil
    }

    /// 残り時間（秒）。0未満にはならない。
    public func remaining(at date: Date) -> TimeInterval {
        max(duration - elapsed(at: date), 0)
    }

    public func isFinished(at date: Date) -> Bool {
        remaining(at: date) <= 0
    }

    /// 長さを延ばす。
    public mutating func extend(by seconds: TimeInterval) {
        duration += max(seconds, 0)
    }

    /// 円の表示に使う全体の長さ。延長で残りが最初の長さを超えたときだけ大きくなる。
    public func ringTotal(at date: Date) -> TimeInterval {
        max(initialDuration, remaining(at: date))
    }

    private func elapsed(at date: Date) -> TimeInterval {
        guard let startedAt else { return elapsedBeforeStart }
        return elapsedBeforeStart + max(date.timeIntervalSince(startedAt), 0)
    }
}
