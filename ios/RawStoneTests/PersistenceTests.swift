import Testing
import SwiftData
import Foundation
import RawStoneKit
@testable import RawStone

@MainActor @Suite struct PersistenceTests {
    let context: ModelContext
    init() throws { context = ModelContext(try makeContainer(inMemory: true)) }

    @Test func seedingTwiceDoesNotDuplicate() throws {
        try RoutineStore.seedIfNeeded(context)
        try RoutineStore.seedIfNeeded(context)
        #expect(try context.fetchCount(FetchDescriptor<RoutineRecord>()) == 4)
        let upper = try RoutineStore.routine(.upper, in: context)
        #expect(RoutineStore.exercises(of: upper).map(\.name) == DefaultData.exercises(for: .upper).map(\.name))
        #expect(upper.defaultSets == 3)
    }

    @Test func replaceKeepsOrderAndSanitizes() throws {
        try RoutineStore.seedIfNeeded(context)
        let lower = try RoutineStore.routine(.lower, in: context)
        let edited = [Exercise(name: "B", kind: .time, goal: 0, restSeconds: -1), Exercise(name: "A", kind: .reps, goal: 5, restSeconds: 30)]
        try RoutineStore.replace(lower, exercises: edited, defaultSets: 9, in: context)
        let reread = RoutineStore.exercises(of: try RoutineStore.routine(.lower, in: context))
        #expect(reread.map(\.name) == ["B", "A"])
        #expect(reread[0].goal == 1 && reread[0].restSeconds == 0)
        #expect(lower.defaultSets == 5)
        #expect(try context.fetchCount(FetchDescriptor<ExerciseRecord>()) == 2 + 5 + 4 + 2) // lower 2件 + upper 5 + hiit 4 + recovery 2（古い lower の3件は消える）
    }

    @Test func replaceWithNoExercisesKeepsMenuEmpty() throws {
        try RoutineStore.seedIfNeeded(context)
        let hiit = try RoutineStore.routine(.hiit, in: context)
        try RoutineStore.replace(hiit, exercises: [], defaultSets: 2, in: context)
        // 空にしたメニューは、読み直しても初期データで埋め直さない。
        let reread = try RoutineStore.routine(.hiit, in: context)
        #expect(RoutineStore.exercises(of: reread).isEmpty)
        #expect(reread.defaultSets == 2)
        #expect(try context.fetchCount(FetchDescriptor<RoutineRecord>()) == 4)
    }

    @Test func savedSessionsFeedStreak() throws {
        let now = Date()
        try RoutineStore.saveSession(routineKey: .hiit, totalSets: 5,
                                     steps: [CompletedStep(name: "A", set: 1, value: 15, kind: .reps)], at: now, in: context)
        #expect(try RoutineStore.sessionDates(in: context).count == 1)
        #expect(Streak.current(sessionDates: try RoutineStore.sessionDates(in: context), today: now) == 1)
    }
}
