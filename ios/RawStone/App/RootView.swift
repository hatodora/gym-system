import SwiftUI

/// アプリの一番外側。ワークアウト中は全画面で進行画面を出す。
struct RootView: View {
    @State private var session = WorkoutSession(
        notifier: LiveRestNotifier(),
        feedback: LiveCompletionSound()
    )

    var body: some View {
        NavigationStack {
            TodayView(session: session)
        }
        .fullScreenCover(isPresented: isWorkingOut) {
            WorkoutFlowView(session: session)
        }
    }

    /// 閉じるのは中止か保存のときだけなので、外から false にされても何もしない。
    private var isWorkingOut: Binding<Bool> {
        Binding(get: { session.engine != nil }, set: { _ in })
    }
}
