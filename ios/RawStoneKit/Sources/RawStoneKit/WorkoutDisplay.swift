import Foundation

/// ワークアウト中と履歴の画面に出す文字と、フォーム確認用のリンク。
public enum WorkoutDisplay {
    /// JavaScript の `encodeURIComponent` とほぼ同じ。`&` `+` `=` なども符号化する。
    private static let unreserved = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    )

    /// 「\(種目名) フォーム」で YouTube を検索するページ。Web 版と同じ。
    public static func formHelpURL(for exerciseName: String) -> URL {
        let query = "\(exerciseName) フォーム"
            .addingPercentEncoding(withAllowedCharacters: unreserved) ?? ""
        // 符号化済みなので、ここで作る文字列は必ず URL として正しい。
        return URL(string: "https://www.youtube.com/results?search_query=\(query)")!
    }

    /// 残り時間を `mm:ss` で。端数は切り上げ（0.2秒残っていれば 00:01）。
    public static func clock(_ remaining: TimeInterval) -> String {
        let total = wholeSeconds(remaining)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    /// 読み上げ用の残り時間。「1分30秒」「45秒」。
    public static func spokenDuration(_ remaining: TimeInterval) -> String {
        let total = wholeSeconds(remaining)
        let minutes = total / 60
        let seconds = total % 60
        if minutes == 0 { return "\(seconds)秒" }
        return seconds == 0 ? "\(minutes)分" : "\(minutes)分\(seconds)秒"
    }

    /// 目標値・実績値に単位を付ける。「15回」「30秒」。
    public static func valueText(_ value: Int, kind: ExerciseKind) -> String {
        "\(value)\(kind == .reps ? "回" : "秒")"
    }

    // MARK: 履歴

    private static let weekdayNames = ["日", "月", "火", "水", "木", "金", "土"]

    /// 履歴の日付。「12月6日（日）」。今年でなければ頭に「2025年」を付ける。
    /// 日付の区切りは `calendar` のタイムゾーンで決める。
    public static func historyDate(_ date: Date, now: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day, .weekday], from: date)
        let weekday = weekdayNames[(parts.weekday ?? 1) - 1]
        let monthDay = "\(parts.month ?? 0)月\(parts.day ?? 0)日（\(weekday)）"
        guard parts.year != calendar.component(.year, from: now) else { return monthDay }
        return "\(parts.year ?? 0)年\(monthDay)"
    }

    /// 履歴の中身。「4種目 × 3セット」。種目数は1セット目に行った数で数える（同じ名前の種目も別に数える）。
    public static func historySummary(steps: [CompletedStep], totalSets: Int) -> String {
        let exercises = steps.filter { $0.set == 1 }.count
        return "\(exercises)種目 × \(totalSets)セット"
    }

    private static func wholeSeconds(_ remaining: TimeInterval) -> Int {
        Int(max(remaining, 0).rounded(.up))
    }
}
