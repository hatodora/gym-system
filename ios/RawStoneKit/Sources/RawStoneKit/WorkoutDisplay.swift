import Foundation

/// ワークアウト中の画面に出す文字と、フォーム確認用のリンク。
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

    private static func wholeSeconds(_ remaining: TimeInterval) -> Int {
        Int(max(remaining, 0).rounded(.up))
    }
}
