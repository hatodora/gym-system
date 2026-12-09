import Foundation

/// 連続してワークアウトした日数。
public enum Streak {
    /// 今日、または今日まだなら昨日から、1日ずつさかのぼって続いている日数。
    /// 同じ日に何回やっても1日と数える。日の境目は `calendar` のタイムゾーンで決まる。
    public static func current(sessionDates: [Date], today: Date, calendar: Calendar = .current) -> Int {
        let days = Set(sessionDates.map { calendar.startOfDay(for: $0) })
        let todayStart = calendar.startOfDay(for: today)

        var day: Date
        if days.contains(todayStart) {
            day = todayStart
        } else if let yesterday = calendar.date(byAdding: .day, value: -1, to: todayStart),
                  days.contains(yesterday) {
            day = yesterday
        } else {
            return 0
        }

        var count = 0
        while days.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }
}
