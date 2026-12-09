import SwiftUI
import RawStoneKit

/// 種目1つの編集。変更はすぐ編集中のメニューに反映され、保存はメニューの画面で行う。
struct ExerciseFormView: View {
    @Binding var exercise: Exercise

    private enum Field { case name, goal, rest, tips }
    @FocusState private var focus: Field?

    var body: some View {
        Form {
            Section("種目名") {
                // 1行の入力欄にする。改行が入らず、Return でそのまま入力を終えられる。
                // （縦に伸びる欄で改行をコードで消すと、日本語の変換中の文字が消えることがあった）
                TextField("名称未設定", text: $exercise.name)
                    .focused($focus, equals: .name)
                    .submitLabel(.done)
            }

            Section {
                Picker("タイプ", selection: $exercise.kind) {
                    Text("回数").tag(ExerciseKind.reps)
                    Text("時間").tag(ExerciseKind.time)
                }
                numberRow("目標値", value: $exercise.goal, unit: exercise.kind == .reps ? "回" : "秒", field: .goal)
                numberRow("休憩", value: $exercise.restSeconds, unit: "秒", field: .rest)
            } footer: {
                Text("目標値は1以上、休憩は0秒以上で保存されます。")
            }

            Section("コツ") {
                TextField("フォームを意識して", text: $exercise.tips, axis: .vertical)
                    .lineLimit(2...6)
                    .focused($focus, equals: .tips)
            }
        }
        .navigationTitle("種目の編集")
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            // 数字キーボードには Return が無いので、入力中だけナビゲーションバーに「完了」を出す。
            // （キーボード上のツールバーは iOS 27 で SwiftUI の不正なフレーム警告が出るため使わない）
            if focus != nil {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { focus = nil }
                }
            }
        }
    }

    /// 数字だけを入れる欄。4桁まで（目標・休憩としては十分）。
    private func numberRow(_ title: String, value: Binding<Int>, unit: String, field: Field) -> some View {
        let text = Binding<String>(
            get: { String(value.wrappedValue) },
            set: { input in
                let digits = String(input.filter(\.isASCIIDigit).prefix(4))
                value.wrappedValue = Int(digits) ?? 0
            }
        )
        return LabeledContent(title) {
            HStack(spacing: 4) {
                TextField(title, text: text)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .focused($focus, equals: field)
                Text(unit)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private extension Character {
    var isASCIIDigit: Bool { ("0"..."9").contains(self) }
}
