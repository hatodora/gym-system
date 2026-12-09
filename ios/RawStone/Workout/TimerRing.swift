import SwiftUI
import RawStoneKit

/// 残り時間を `mm:ss` と円で見せる。円はアクセントカラーで、減るほど短くなる。
struct TimerRing: View {
    let remaining: TimeInterval
    let total: TimeInterval

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var diameter: CGFloat = 240

    private var progress: Double {
        guard total > 0 else { return 0 }
        return min(max(remaining / total, 0), 1)
    }

    var body: some View {
        // 文字が大きい設定でも画面の幅に収まるよう、円の大きさに上限を設ける。
        let size = min(diameter, 300)
        ZStack {
            Circle()
                .stroke(.quaternary, lineWidth: 12)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(.tint, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .linear(duration: 0.25), value: progress)
            Text(WorkoutDisplay.clock(remaining))
                .font(.system(size: size * 0.24, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .padding(.horizontal, 24)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("残り時間")
        .accessibilityValue(WorkoutDisplay.spokenDuration(remaining))
    }
}

#Preview {
    VStack(spacing: 32) {
        TimerRing(remaining: 42, total: 60)
        TimerRing(remaining: 0, total: 30)
    }
}
