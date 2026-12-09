import Testing
import Foundation
@testable import RawStoneKit

@Test func weeklyScheduleStartsOnSunday() {
    #expect(DefaultData.weeklySchedule == [.recovery, .upper, .lower, .recovery, .upper, .lower, .hiit])
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    let sunday = cal.date(from: DateComponents(year: 2026, month: 12, day: 6, hour: 9))!
    let saturday = cal.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 9))!
    #expect(DefaultData.routineKey(for: sunday, calendar: cal) == .recovery)
    #expect(DefaultData.routineKey(for: saturday, calendar: cal) == .hiit)
}

@Test func defaultMenusMatchWebVersion() {
    let upper = DefaultData.exercises(for: .upper)
    #expect(upper.map(\.name) == ["デクライン・プッシュアップ", "ワイド・プッシュアップ", "ディップス (椅子)", "ドアフレーム・ロウ", "腹筋サーキット"])
    #expect(upper[0].goal == 15 && upper[0].restSeconds == 60 && upper[0].kind == .reps)
    #expect(upper[0].tips == "鎖骨が床につくイメージで深く。")
    let hiit = DefaultData.exercises(for: .hiit)
    #expect(hiit[1].name == "マウンテン・クライマー" && hiit[1].kind == .time && hiit[1].goal == 30)
    #expect(DefaultData.exercises(for: .recovery).map(\.goal) == [300, 60])
    #expect(DefaultData.exercises(for: .lower).count == 3)
    #expect(RoutineKey.allCases.map { DefaultData.defaultSets(for: $0) } == [3, 3, 5, 1])
}
