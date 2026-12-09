import SwiftUI
import UIKit
import RawStoneKit

/// ワークアウト中の全画面。進み具合に合わせて種目・休憩・まとめを切り替える。
struct WorkoutFlowView: View {
    let session: WorkoutSession

    @Environment(\.scenePhase) private var scenePhase
    @State private var isConfirmingAbandon = false

    var body: some View {
        NavigationStack {
            // 表示の更新は TimelineView、状態を進めるのは下の .task と役割を分ける。
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                content(at: context.date)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if session.engine?.phase != .finished {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("中止") { isConfirmingAbandon = true }
                            // ボタンに付けると、確認がこのボタンから出る。
                            .confirmationDialog(
                                "ワークアウトを中止しますか？",
                                isPresented: $isConfirmingAbandon,
                                titleVisibility: .visible
                            ) {
                                Button("中止する", role: .destructive) { session.abandon() }
                                Button("続ける", role: .cancel) {}
                            } message: {
                                Text("記録は保存されません。")
                            }
                    }
                }
            }
        }
        .sensoryFeedback(.success, trigger: session.feedbackCount)
        .task {
            // タイマーや休憩の終わりを見張る。画面が閉じると止まる。
            while !Task.isCancelled {
                session.tick()
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background: session.didEnterBackground()
            case .active: session.didBecomeActive()
            default: break
            }
        }
        // ワークアウト中は画面が消えないようにする。
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    @ViewBuilder
    private func content(at date: Date) -> some View {
        if let engine = session.engine {
            switch engine.phase {
            case .active:
                if let exercise = engine.currentExercise {
                    ActiveStepView(session: session, engine: engine, exercise: exercise, date: date)
                }
            case .resting:
                if let rest = engine.restTimer {
                    RestView(session: session, engine: engine, rest: rest, date: date)
                }
            case .finished:
                SummaryView(session: session, engine: engine)
            }
        }
    }
}
