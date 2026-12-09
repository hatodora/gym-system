import SwiftUI
import SwiftData
import RawStoneKit

/// 全部終わったあとのまとめ。保存してからホームへ戻る。
struct SummaryView: View {
    let session: WorkoutSession
    let engine: WorkoutEngine

    @Environment(\.modelContext) private var modelContext
    @State private var saveError: String?

    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 56))
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                    Text("お疲れ様でした")
                        .font(.title.bold())
                    if let key = session.routineKey {
                        Text("\(key.label)・\(engine.totalSets)セット")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .listRowBackground(Color.clear)
                .accessibilityElement(children: .combine)
            }

            Section("記録") {
                ForEach(Array(engine.completed.enumerated()), id: \.offset) { _, step in
                    StepResultRow(step: step)
                }
            }
        }
        .safeAreaInset(edge: .bottom) { saveBar }
        .alert(
            "保存できませんでした",
            isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } }),
            presenting: saveError
        ) { _ in
            Button("もう一度試す") { save() }
            Button("保存せずに閉じる", role: .destructive) { session.abandon() }
            Button("キャンセル", role: .cancel) {}
        } message: { message in
            Text(message)
        }
    }

    private var saveBar: some View {
        Button {
            save()
        } label: {
            Label("保存してホームへ", systemImage: "square.and.arrow.down")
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

    private func save() {
        do {
            try session.saveAndFinish(in: modelContext)
        } catch {
            saveError = error.localizedDescription
        }
    }
}

/// まとめの1行。種目名・セット番号・値。
private struct StepResultRow: View {
    let step: CompletedStep

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(step.name)
                Text("セット \(step.set)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(WorkoutDisplay.valueText(step.value, kind: step.kind))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .fixedSize()
        }
        .accessibilityElement(children: .combine)
    }
}
