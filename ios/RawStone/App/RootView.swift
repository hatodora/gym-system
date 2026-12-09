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
            WorkoutPlaceholderView(session: session)
        }
    }

    /// 閉じるのは中止か保存のときだけなので、外から false にされても何もしない。
    private var isWorkingOut: Binding<Bool> {
        Binding(get: { session.engine != nil }, set: { _ in })
    }
}

/// 仮の進行画面。Task 8 で `WorkoutFlowView` に置き換える。
private struct WorkoutPlaceholderView: View {
    let session: WorkoutSession

    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "ワークアウト中",
                systemImage: "figure.strengthtraining.traditional",
                description: Text(session.engine?.currentExercise?.name ?? "")
            )
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("中止", role: .destructive) { session.abandon() }
                }
            }
        }
    }
}
