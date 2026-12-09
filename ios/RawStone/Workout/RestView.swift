import SwiftUI
import RawStoneKit

/// 休憩の画面。時間が来たら自動で次の種目へ進む（進めるのは `WorkoutSession.tick`）。
struct RestView: View {
    let session: WorkoutSession
    let engine: WorkoutEngine
    let rest: CountdownTimer
    /// 表示に使う時刻（TimelineView から渡される）。
    let date: Date

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("休憩中")
                    .font(.largeTitle.bold())
                Text("次は: \(engine.restNextLabel)")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                TimerRing(remaining: rest.remaining(at: date), total: rest.ringTotal(at: date))
                    .padding(.top, 12)
            }
            .padding(.horizontal)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom) { buttons }
    }

    private var buttons: some View {
        // 文字が大きいときは横に並べると切れるので縦に積む。
        let stacked = dynamicTypeSize.isAccessibilitySize
        let layout = stacked
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        return layout {
            Button {
                session.addRest(seconds: 10)
            } label: {
                Text("+10秒")
                    .font(.headline)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: stacked ? .infinity : nil)
            }
            .buttonStyle(.bordered)
            .fixedSize(horizontal: !stacked, vertical: false)
            .accessibilityLabel("休憩を10秒延ばす")

            Button {
                session.skipRest()
            } label: {
                Text("スキップして開始")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .controlSize(.large)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityShowsLargeContentViewer()
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(.bar)
    }
}
