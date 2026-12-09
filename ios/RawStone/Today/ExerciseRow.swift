import SwiftUI
import RawStoneKit

/// 種目一覧の1行。名前・コツ（1行で省略）・目標値と単位。
struct ExerciseRow: View {
    let exercise: Exercise

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // 文字が大きいときは、目標値を名前の下に回して名前を削らない。
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))

        layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.body)
                if !exercise.tips.isEmpty {
                    Text(exercise.tips)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(goalText)
                .font(.body.monospacedDigit())
                .foregroundStyle(.secondary)
                .fixedSize()
        }
        .accessibilityElement(children: .combine)
    }

    private var goalText: String {
        WorkoutDisplay.valueText(exercise.goal, kind: exercise.kind)
    }
}

#Preview {
    List {
        ExerciseRow(exercise: DefaultData.exercises(for: .upper)[0])
        ExerciseRow(exercise: DefaultData.exercises(for: .recovery)[0])
        ExerciseRow(exercise: Exercise(
            name: "とても長い種目名のテスト用・ワンアーム・デクライン・プッシュアップ・ウィズ・ポーズ",
            kind: .reps, goal: 12, restSeconds: 60,
            tips: "コツの文章が長い場合は1行で省略されることを確かめるための文章です。"
        ))
    }
}
