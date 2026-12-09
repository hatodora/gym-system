import Foundation
import SwiftData
import RawStoneKit

/// メニューと記録の読み書き。画面からはここを通して保存する。
@MainActor
enum RoutineStore {
    /// メニューが1件もないときだけ、初期データを入れる。
    static func seedIfNeeded(_ context: ModelContext) throws {
        guard try context.fetchCount(FetchDescriptor<RoutineRecord>()) == 0 else { return }
        for key in RoutineKey.allCases {
            insertDefault(key, in: context)
        }
        try context.save()
    }

    /// 指定したメニュー。見つからないときは初期データで作り直す。
    static func routine(_ key: RoutineKey, in context: ModelContext) throws -> RoutineRecord {
        let raw = key.rawValue
        var descriptor = FetchDescriptor<RoutineRecord>(predicate: #Predicate { $0.key == raw })
        descriptor.fetchLimit = 1
        if let found = try context.fetch(descriptor).first {
            return found
        }
        let created = insertDefault(key, in: context)
        try context.save()
        return created
    }

    /// メニューの種目を並び順で。
    static func exercises(of routine: RoutineRecord) -> [Exercise] {
        routine.exercises
            .sorted { $0.order < $1.order }
            .map { record in
                Exercise(
                    id: record.id,
                    name: record.name,
                    kind: ExerciseKind(rawValue: record.kindRaw) ?? .reps,
                    goal: record.goal,
                    restSeconds: record.restSeconds,
                    tips: record.tips
                )
            }
    }

    /// 編集画面の内容で、メニューの種目とセット数を置き換える。
    /// 入力は安全な値に直し、セット数は 1...5 に収める。
    static func replace(
        _ routine: RoutineRecord,
        exercises: [Exercise],
        defaultSets: Int,
        in context: ModelContext
    ) throws {
        for old in routine.exercises {
            context.delete(old)
        }
        routine.exercises = []
        for (index, exercise) in exercises.enumerated() {
            let record = ExerciseRecord(exercise.sanitized(), order: index)
            context.insert(record)
            routine.exercises.append(record)
        }
        routine.defaultSets = min(max(defaultSets, 1), 5)
        try context.save()
    }

    /// 終えたワークアウトを記録する。
    static func saveSession(
        routineKey: RoutineKey,
        totalSets: Int,
        steps: [CompletedStep],
        at date: Date,
        in context: ModelContext
    ) throws {
        context.insert(WorkoutSessionRecord(
            date: date, routineKey: routineKey.rawValue, totalSets: totalSets, steps: steps
        ))
        try context.save()
    }

    /// 記録した日時の一覧。ストリークの計算に使う。
    static func sessionDates(in context: ModelContext) throws -> [Date] {
        var descriptor = FetchDescriptor<WorkoutSessionRecord>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        descriptor.propertiesToFetch = [\.date]
        return try context.fetch(descriptor).map(\.date)
    }

    @discardableResult
    private static func insertDefault(_ key: RoutineKey, in context: ModelContext) -> RoutineRecord {
        let routine = RoutineRecord(key: key.rawValue, defaultSets: DefaultData.defaultSets(for: key))
        context.insert(routine)
        for (index, exercise) in DefaultData.exercises(for: key).enumerated() {
            let record = ExerciseRecord(exercise, order: index)
            context.insert(record)
            routine.exercises.append(record)
        }
        return routine
    }
}
