import SwiftUI
import RawStoneKit

/// 種目の画面。回数型は目標回数、時間型はタイマーを出す。
struct ActiveStepView: View {
    let session: WorkoutSession
    let engine: WorkoutEngine
    let exercise: Exercise
    /// 表示に使う時刻（TimelineView から渡される）。
    let date: Date

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("セット \(engine.currentSet) / \(engine.totalSets)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                header

                Text("次は: \(engine.nextLabel)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                tips

                switch exercise.kind {
                case .reps:
                    repsGoal
                case .time:
                    if let timer = engine.stepTimer {
                        timeControls(timer)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom) { finishBar }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(exercise.name)
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            Link(destination: WorkoutDisplay.formHelpURL(for: exercise.name)) {
                Image(systemName: "questionmark.circle")
                    .font(.title2)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel("フォームの動画を探す")
        }
    }

    private var tips: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("ポイント", systemImage: "lightbulb")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(exercise.tips.isEmpty ? "フォームを意識して" : exercise.tips)
                .font(.callout)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(.fill.tertiary, in: .rect(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }

    private var repsGoal: some View {
        VStack(spacing: 0) {
            Text("\(exercise.goal)")
                .font(.system(size: 96, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.tint)
            Text("回")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        // もともと十分大きいので、文字サイズの設定で画面からあふれないよう上限を決める。
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("目標 \(exercise.goal)回")
    }

    private func timeControls(_ timer: CountdownTimer) -> some View {
        let remaining = timer.remaining(at: date)
        let isFinished = remaining <= 0
        return VStack(spacing: 20) {
            TimerRing(remaining: remaining, total: timer.ringTotal(at: date))

            Button {
                session.toggleStepTimer()
            } label: {
                Label(toggleTitle(timer, remaining: remaining),
                      systemImage: toggleIcon(timer, isFinished: isFinished))
                    .font(.headline)
                    .frame(maxWidth: 280)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(isFinished)
        }
    }

    private func toggleTitle(_ timer: CountdownTimer, remaining: TimeInterval) -> String {
        if remaining <= 0 { return "時間です" }
        if timer.isRunning { return "一時停止" }
        return remaining >= timer.duration ? "スタート" : "再開"
    }

    private func toggleIcon(_ timer: CountdownTimer, isFinished: Bool) -> String {
        if isFinished { return "checkmark" }
        return timer.isRunning ? "pause.fill" : "play.fill"
    }

    private var finishBar: some View {
        Button {
            session.finishCurrentStep()
        } label: {
            Label("完了して次へ", systemImage: "checkmark")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityShowsLargeContentViewer()
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(.bar)
    }
}
