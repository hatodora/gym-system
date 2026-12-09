import Foundation
import SwiftData
import RawStoneKit

/// 保存データの第1版。モデルを変えるときは V2 を足し、`RawStoneMigrationPlan` に段階を加える。
enum RawStoneSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [RoutineRecord.self, ExerciseRecord.self, WorkoutSessionRecord.self]
    }

    /// メニュー（上半身 A など）1つ。
    @Model final class RoutineRecord {
        @Attribute(.unique) var key: String
        var defaultSets: Int
        @Relationship(deleteRule: .cascade, inverse: \ExerciseRecord.routine)
        var exercises: [ExerciseRecord] = []

        init(key: String, defaultSets: Int) {
            self.key = key
            self.defaultSets = defaultSets
        }
    }

    /// メニューの中の種目1つ。`order` が並び順。
    @Model final class ExerciseRecord {
        var id: UUID
        var name: String
        var kindRaw: String
        var goal: Int
        var restSeconds: Int
        var tips: String
        var order: Int
        var routine: RoutineRecord?

        init(_ exercise: Exercise, order: Int) {
            self.id = exercise.id
            self.name = exercise.name
            self.kindRaw = exercise.kind.rawValue
            self.goal = exercise.goal
            self.restSeconds = exercise.restSeconds
            self.tips = exercise.tips
            self.order = order
        }
    }

    /// 終えたワークアウト1回分の記録。`steps` は検索条件に使わない。
    @Model final class WorkoutSessionRecord {
        var date: Date
        var routineKey: String
        var totalSets: Int
        var steps: [CompletedStep]

        init(date: Date, routineKey: String, totalSets: Int, steps: [CompletedStep]) {
            self.date = date
            self.routineKey = routineKey
            self.totalSets = totalSets
            self.steps = steps
        }
    }
}

typealias RoutineRecord = RawStoneSchemaV1.RoutineRecord
typealias ExerciseRecord = RawStoneSchemaV1.ExerciseRecord
typealias WorkoutSessionRecord = RawStoneSchemaV1.WorkoutSessionRecord

enum RawStoneMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [RawStoneSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

/// アプリとテストで使う保存先。テストでは `inMemory: true` にする。
func makeContainer(inMemory: Bool) throws -> ModelContainer {
    let schema = Schema(versionedSchema: RawStoneSchemaV1.self)
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
    return try ModelContainer(
        for: schema,
        migrationPlan: RawStoneMigrationPlan.self,
        configurations: configuration
    )
}
