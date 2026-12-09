import Foundation
import UserNotifications

/// 休憩やタイマーの終了を、アプリが裏にあるときに知らせる。
@MainActor
protocol RestNotifying {
    func requestAuthorizationIfNeeded() async
    func schedule(at date: Date, title: String, body: String)
    func cancelAll()
}

/// `UNUserNotificationCenter` を使う本物の通知。
@MainActor
final class LiveRestNotifier: RestNotifying {
    private let center = UNUserNotificationCenter.current()

    /// まだ聞いていないときだけ、通知の許可を求める（初回だけ OS のダイアログが出る）。
    func requestAuthorizationIfNeeded() async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    /// 指定した時刻に1回だけ知らせる。残りが1秒未満なら予約しない。
    func schedule(at date: Date, title: String, body: String) {
        let interval = date.timeIntervalSinceNow
        guard interval >= 1 else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger))
    }

    /// 予約と、通知センターに残っている通知を消す。
    func cancelAll() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }
}
