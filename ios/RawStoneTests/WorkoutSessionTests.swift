import Testing
import SwiftData
import Foundation
import RawStoneKit
@testable import RawStone

@MainActor final class FakeNotifier: RestNotifying {
    var scheduled: [(Date, String, String)] = []; var cancelCount = 0
    func requestAuthorizationIfNeeded() async {}
    func schedule(at date: Date, title: String, body: String) { scheduled.append((date, title, body)) }
    func cancelAll() { cancelCount += 1; scheduled.removeAll() }
}
@MainActor final class FakeFeedback: CompletionFeedback { var plays = 0; func play() { plays += 1 } }

@MainActor @Suite struct WorkoutSessionTests {
    let notifier = FakeNotifier(); let feedback = FakeFeedback()
    let a = Exercise(name: "A", kind: .reps, goal: 15, restSeconds: 60)
    let b = Exercise(name: "B", kind: .reps, goal: 10, restSeconds: 0)

    @Test func emptyMenuDoesNotStart() {
        let s = WorkoutSession(notifier: notifier, feedback: feedback)
        #expect(s.start(routineKey: .upper, exercises: [], sets: 3) == false)
        #expect(s.engine == nil)
    }

    @Test func backgroundDuringRestSchedulesRestEnd() {
        var now = Date(timeIntervalSince1970: 1_000)
        let s = WorkoutSession(now: { now }, notifier: notifier, feedback: feedback)
        _ = s.start(routineKey: .upper, exercises: [a, b], sets: 1)
        s.finishCurrentStep()
        s.didEnterBackground()
        #expect(notifier.scheduled.count == 1)
        #expect(notifier.scheduled[0].0 == now + 60)
        #expect(notifier.scheduled[0].1 == "休憩終了")
        #expect(notifier.scheduled[0].2 == "次は: B")
        now += 600
        s.didBecomeActive()
        #expect(notifier.scheduled.isEmpty)
        #expect(s.engine?.stepIndex == 1 && s.engine?.phase == .active)
        #expect(feedback.plays == 1)
    }

    @Test func abandonLeavesNoRecord() throws {
        let context = ModelContext(try makeContainer(inMemory: true))
        let s = WorkoutSession(notifier: notifier, feedback: feedback)
        _ = s.start(routineKey: .upper, exercises: [a], sets: 1)
        s.abandon()
        #expect(s.engine == nil)
        #expect(try RoutineStore.sessionDates(in: context).isEmpty)
    }

    @Test func saveOnlyWhenFinished() throws {
        let context = ModelContext(try makeContainer(inMemory: true))
        let s = WorkoutSession(notifier: notifier, feedback: feedback)
        _ = s.start(routineKey: .hiit, exercises: [b], sets: 1)
        try s.saveAndFinish(in: context)                       // まだ終わっていない → 保存しない
        #expect(try RoutineStore.sessionDates(in: context).isEmpty)
        s.finishCurrentStep()
        try s.saveAndFinish(in: context)
        let records = try context.fetch(FetchDescriptor<WorkoutSessionRecord>())
        #expect(records.count == 1 && records[0].routineKey == "hiit" && records[0].steps.count == 1)
        #expect(s.engine == nil)
    }
}
