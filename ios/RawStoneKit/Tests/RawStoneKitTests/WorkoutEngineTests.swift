import Testing
import Foundation
@testable import RawStoneKit

private let a = Exercise(name: "A", kind: .reps, goal: 15, restSeconds: 60)
private let b = Exercise(name: "B", kind: .time, goal: 30, restSeconds: 0)
private let c = Exercise(name: "C", kind: .reps, goal: 10, restSeconds: 90)
private let t0 = Date(timeIntervalSince1970: 1_000)

@Test func emptyMenuCannotStart() {
    #expect(throws: WorkoutEngine.StartError.emptyMenu) { try WorkoutEngine(exercises: [], totalSets: 3) }
}

@Test func setsAreClampedToOneThroughFive() throws {
    #expect(try WorkoutEngine(exercises: [a], totalSets: 0).totalSets == 1)
    #expect(try WorkoutEngine(exercises: [a], totalSets: 9).totalSets == 5)
}

@Test func restThenAutoAdvance() throws {
    var e = try WorkoutEngine(exercises: [a, b, c], totalSets: 2)
    #expect(e.phase == .active && e.stepIndex == 0 && e.currentSet == 1)
    #expect(e.nextLabel == "B")
    e.finishCurrentStep(at: t0)
    #expect(e.phase == .resting)
    #expect(e.restTimer?.remaining(at: t0) == 60)
    #expect(e.restNextLabel == "B")
    #expect(e.completed == [CompletedStep(name: "A", set: 1, value: 15, kind: .reps)])
    let early = e.tick(at: t0 + 59)
    #expect(early == .none)
    let ended = e.tick(at: t0 + 60)
    #expect(ended == .restEnded)
    #expect(e.phase == .active && e.stepIndex == 1)
    #expect(e.stepTimer?.remaining(at: t0 + 60) == 30)
    #expect(e.stepTimer?.isRunning == false)
}

@Test func longBackgroundAdvancesExactlyOneStep() throws {
    var e = try WorkoutEngine(exercises: [a, b, c], totalSets: 2)
    e.finishCurrentStep(at: t0)
    let event = e.tick(at: t0 + 3_600)
    #expect(event == .restEnded)
    #expect(e.stepIndex == 1 && e.currentSet == 1 && e.phase == .active)
}

@Test func zeroRestSkipsRestAndLastStepOfSetWrapsToNextSet() throws {
    var e = try WorkoutEngine(exercises: [a, b, c], totalSets: 2)
    e.finishCurrentStep(at: t0); _ = e.tick(at: t0 + 60)   // A → B
    e.finishCurrentStep(at: t0 + 100)                       // B（休憩0）→ すぐ C
    #expect(e.phase == .active && e.stepIndex == 2)
    #expect(e.nextLabel == "次のセットへ")
    e.finishCurrentStep(at: t0 + 110)                       // C → 休憩
    #expect(e.restNextLabel == "A")
    e.skipRest()
    #expect(e.stepIndex == 0 && e.currentSet == 2 && e.phase == .active)
}

@Test func lastStepOfLastSetFinishesWithoutRest() throws {
    var e = try WorkoutEngine(exercises: [c], totalSets: 2)
    e.finishCurrentStep(at: t0); e.skipRest()
    #expect(e.currentSet == 2 && e.nextLabel == "完了")
    e.finishCurrentStep(at: t0 + 200)
    #expect(e.phase == .finished)
    #expect(e.restTimer == nil)
    #expect(e.currentExercise == nil)
    #expect(e.completed.count == 2)
}

@Test func addRestExtendsCurrentRest() throws {
    var e = try WorkoutEngine(exercises: [a, b], totalSets: 1)
    e.finishCurrentStep(at: t0)
    e.addRest(seconds: 10)
    #expect(e.restTimer?.remaining(at: t0 + 50) == 20)
    let before = e.tick(at: t0 + 65)
    #expect(before == .none)
    let after = e.tick(at: t0 + 70)
    #expect(after == .restEnded)
}

@Test func timedStepReportsEndOnceAndWaitsForUser() throws {
    var e = try WorkoutEngine(exercises: [b, a], totalSets: 1)
    e.toggleStepTimer(at: t0)
    #expect(e.stepTimer?.isRunning == true)
    let first = e.tick(at: t0 + 30)
    #expect(first == .stepTimerEnded)
    let second = e.tick(at: t0 + 31)
    #expect(second == .none)
    #expect(e.stepTimer?.isRunning == false)
    #expect(e.phase == .active && e.stepIndex == 0)
}
