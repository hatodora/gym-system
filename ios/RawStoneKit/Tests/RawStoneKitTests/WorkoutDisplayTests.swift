import Foundation
import Testing
@testable import RawStoneKit

struct WorkoutDisplayTests {
    @Test func formHelpURLEncodesNameAndSuffix() {
        let url = WorkoutDisplay.formHelpURL(for: "プッシュアップ")
        #expect(url.absoluteString ==
            "https://www.youtube.com/results?search_query=%E3%83%97%E3%83%83%E3%82%B7%E3%83%A5%E3%82%A2%E3%83%83%E3%83%97%20%E3%83%95%E3%82%A9%E3%83%BC%E3%83%A0")
    }

    @Test func formHelpURLEncodesQuerySeparators() {
        let url = WorkoutDisplay.formHelpURL(for: "A&B+C=D")
        #expect(url.absoluteString.hasSuffix("search_query=A%26B%2BC%3DD%20%E3%83%95%E3%82%A9%E3%83%BC%E3%83%A0"))
    }

    @Test func clockRoundsUpPartialSeconds() {
        #expect(WorkoutDisplay.clock(30) == "00:30")
        #expect(WorkoutDisplay.clock(29.1) == "00:30")
        #expect(WorkoutDisplay.clock(0.2) == "00:01")
        #expect(WorkoutDisplay.clock(0) == "00:00")
        #expect(WorkoutDisplay.clock(90) == "01:30")
        #expect(WorkoutDisplay.clock(-3) == "00:00")
    }

    @Test func spokenDurationIsJapanese() {
        #expect(WorkoutDisplay.spokenDuration(90) == "1分30秒")
        #expect(WorkoutDisplay.spokenDuration(60) == "1分")
        #expect(WorkoutDisplay.spokenDuration(4.5) == "5秒")
        #expect(WorkoutDisplay.spokenDuration(0) == "0秒")
    }

    @Test func valueTextUsesUnitForKind() {
        #expect(WorkoutDisplay.valueText(15, kind: .reps) == "15回")
        #expect(WorkoutDisplay.valueText(30, kind: .time) == "30秒")
    }

    // MARK: 履歴

    private var tokyo: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
        tokyo.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    @Test func historyDateShowsMonthDayAndWeekday() {
        let now = date(2026, 12, 9)
        #expect(WorkoutDisplay.historyDate(date(2026, 12, 6), now: now, calendar: tokyo) == "12月6日（日）")
        #expect(WorkoutDisplay.historyDate(date(2026, 1, 3), now: now, calendar: tokyo) == "1月3日（土）")
    }

    @Test func historyDateUsesTheCalendarsTimeZone() {
        // 東京の 12月7日 0:30 は、UTC ではまだ 12月6日。
        let justAfterMidnight = date(2026, 12, 7, 0).addingTimeInterval(30 * 60)
        #expect(WorkoutDisplay.historyDate(justAfterMidnight, now: date(2026, 12, 9), calendar: tokyo) == "12月7日（月）")
    }

    @Test func historyDateAddsYearOnlyForOtherYears() {
        #expect(WorkoutDisplay.historyDate(date(2025, 12, 31), now: date(2026, 1, 2), calendar: tokyo) == "2025年12月31日（水）")
    }

    @Test func historySummaryCountsExercisesInOneSet() {
        let steps = [
            CompletedStep(name: "A", set: 1, value: 15, kind: .reps),
            CompletedStep(name: "B", set: 1, value: 30, kind: .time),
            CompletedStep(name: "A", set: 2, value: 15, kind: .reps),
            CompletedStep(name: "B", set: 2, value: 30, kind: .time),
        ]
        #expect(WorkoutDisplay.historySummary(steps: steps, totalSets: 2) == "2種目 × 2セット")
    }

    @Test func historySummaryCountsSameNamedExercisesSeparately() {
        let steps = [
            CompletedStep(name: "A", set: 1, value: 15, kind: .reps),
            CompletedStep(name: "A", set: 1, value: 10, kind: .reps),
        ]
        #expect(WorkoutDisplay.historySummary(steps: steps, totalSets: 1) == "2種目 × 1セット")
    }
}
