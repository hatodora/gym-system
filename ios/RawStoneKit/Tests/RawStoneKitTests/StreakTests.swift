import Testing
import Foundation
@testable import RawStoneKit

private var tokyo: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Tokyo")!; return c }
private func day(_ d: Int, _ h: Int = 12, _ m: Int = 0) -> Date {
    tokyo.date(from: DateComponents(year: 2026, month: 12, day: d, hour: h, minute: m))!
}

@Test func streakCounting() {
    let today = day(10, 20)
    #expect(Streak.current(sessionDates: [], today: today, calendar: tokyo) == 0)
    #expect(Streak.current(sessionDates: [day(10)], today: today, calendar: tokyo) == 1)
    #expect(Streak.current(sessionDates: [day(9)], today: today, calendar: tokyo) == 1)   // 今日まだでも昨日までは続いている
    #expect(Streak.current(sessionDates: [day(8)], today: today, calendar: tokyo) == 0)   // 1日空いたら途切れる
    #expect(Streak.current(sessionDates: [day(10), day(9), day(8)], today: today, calendar: tokyo) == 3)
    #expect(Streak.current(sessionDates: [day(10, 7), day(10, 21)], today: today, calendar: tokyo) == 1) // 同じ日の2回は1日
    #expect(Streak.current(sessionDates: [day(9, 23, 59), day(10, 0, 1)], today: today, calendar: tokyo) == 2)
    #expect(Streak.current(sessionDates: [day(10), day(8)], today: today, calendar: tokyo) == 1)
}
