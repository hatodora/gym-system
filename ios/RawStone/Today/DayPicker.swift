import SwiftUI

/// 日〜土の7つから曜日を選ぶ。選んでいる曜日は塗りつぶし、今日は色付きの文字で示す。
struct DayPicker: View {
    /// 0 が日曜。
    @Binding var selection: Int
    /// 0 が日曜。
    let today: Int

    static let shortNames = ["日", "月", "火", "水", "木", "金", "土"]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { index in
                dayButton(index)
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
        // 7つを横に並べるので、文字が大きすぎると重なる。上限を決め、長押しで拡大表示できるようにする。
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func dayButton(_ index: Int) -> some View {
        let isSelected = index == selection
        let isToday = index == today
        return Button {
            selection = index
        } label: {
            Text(Self.shortNames[index])
                .font(.body.weight(isToday || isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Color.white : (isToday ? Color.accentColor : Color.primary))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background {
                    if isSelected {
                        Capsule().fill(Color.accentColor)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityShowsLargeContentViewer {
            Text(Self.shortNames[index])
        }
        .accessibilityLabel(isToday ? "\(Self.shortNames[index])曜日、今日" : "\(Self.shortNames[index])曜日")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    @Previewable @State var selection = 2
    DayPicker(selection: $selection, today: 3)
        .padding()
}
