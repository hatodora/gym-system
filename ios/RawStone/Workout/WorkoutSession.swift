import Foundation
import Observation
import SwiftData
import RawStoneKit

/// 画面から使うワークアウトの進行役。
/// 進み方は `WorkoutEngine` に任せ、ここでは時刻・通知・音・保存をつなぐ。
@MainActor @Observable
final class WorkoutSession {
    private(set) var engine: WorkoutEngine?
    private(set) var routineKey: RoutineKey?
    /// 触覚フィードバックのきっかけ。`.sensoryFeedback` の trigger に使う。
    private(set) var feedbackCount = 0

    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let notifier: any RestNotifying
    @ObservationIgnored private let feedback: any CompletionFeedback

    init(
        now: @escaping () -> Date = Date.init,
        notifier: any RestNotifying,
        feedback: any CompletionFeedback
    ) {
        self.now = now
        self.notifier = notifier
        self.feedback = feedback
    }

    /// 始める。種目が0件なら何もせず false を返す。
    func start(routineKey: RoutineKey, exercises: [Exercise], sets: Int) -> Bool {
        guard let engine = try? WorkoutEngine(exercises: exercises, totalSets: sets) else { return false }
        notifier.cancelAll()
        self.engine = engine
        self.routineKey = routineKey
        Task { await self.notifier.requestAuthorizationIfNeeded() }
        return true
    }

    func toggleStepTimer() {
        let date = now()
        engine?.toggleStepTimer(at: date)
    }

    func finishCurrentStep() {
        let date = now()
        engine?.finishCurrentStep(at: date)
    }

    func addRest(seconds: Int) {
        engine?.addRest(seconds: seconds)
    }

    func skipRest() {
        engine?.skipRest()
    }

    /// 画面の更新ごとに呼ぶ。タイマーや休憩が終わっていたら音と触覚で知らせる。
    func tick() {
        guard var engine else { return }
        let event = engine.tick(at: now())
        // 何も起きなかったときは状態を書き換えない（画面の再描画を増やさない）。
        guard event != .none else { return }
        self.engine = engine
        feedback.play()
        feedbackCount += 1
    }

    /// アプリが裏に回ったとき。終わる時刻に通知を予約する。
    func didEnterBackground() {
        notifier.cancelAll()
        guard let engine else { return }
        let date = now()
        switch engine.phase {
        case .resting:
            guard let rest = engine.restTimer else { return }
            notifier.schedule(
                at: date + rest.remaining(at: date),
                title: "休憩終了",
                body: "次は: \(engine.restNextLabel)"
            )
        case .active:
            guard let timer = engine.stepTimer, timer.isRunning,
                  let exercise = engine.currentExercise else { return }
            notifier.schedule(
                at: date + timer.remaining(at: date),
                title: "時間です",
                body: "\(exercise.name) 完了"
            )
        case .finished:
            return
        }
    }

    /// アプリに戻ったとき。予約を取り消し、たった時間の分だけ進める。
    func didBecomeActive() {
        notifier.cancelAll()
        tick()
    }

    /// 記録せずに終える。
    func abandon() {
        engine = nil
        routineKey = nil
        notifier.cancelAll()
    }

    /// 全部終わっているときだけ記録して終える。
    func saveAndFinish(in context: ModelContext) throws {
        guard let engine, engine.phase == .finished, let routineKey else { return }
        try RoutineStore.saveSession(
            routineKey: routineKey,
            totalSets: engine.totalSets,
            steps: engine.completed,
            at: now(),
            in: context
        )
        self.engine = nil
        self.routineKey = nil
        notifier.cancelAll()
    }
}
