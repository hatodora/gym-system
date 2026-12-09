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
}
