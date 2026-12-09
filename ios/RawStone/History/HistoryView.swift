import SwiftUI
import SwiftData
import RawStoneKit

/// これまでに保存したワークアウトの一覧。新しい順。
struct HistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.calendar) private var calendar
    @Query(sort: \WorkoutSessionRecord.date, order: .reverse) private var sessions: [WorkoutSessionRecord]

    var body: some View {
        NavigationStack {
            Group {
                if sessions.isEmpty {
                    ContentUnavailableView {
                        Label("まだ記録がありません", systemImage: "calendar")
                    } description: {
                        Text("ワークアウトを最後まで終えて保存すると、ここに並びます。")
                    }
                } else {
                    List(sessions) { record in
                        HistoryRow(record: record, now: .now, calendar: calendar)
                    }
                }
            }
            .navigationTitle("履歴")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
        }
    }
}

private struct HistoryRow: View {
    let record: WorkoutSessionRecord
    let now: Date
    let calendar: Calendar

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// 将来メニューの種類が変わっても、保存済みの記録は消さずに元の名前で出す。
    private var routineLabel: String {
        RoutineKey(rawValue: record.routineKey)?.label ?? record.routineKey
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // 同じ日に2回あっても見分けられるよう、時刻も添える。
            // 文字が大きいときは横に並べると日付が途中で折り返すので、縦に並べる。
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
            layout {
                Text(WorkoutDisplay.historyDate(record.date, now: now, calendar: calendar))
                    .font(.headline)
                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer()
                }
                Text(record.date, format: .dateTime.hour().minute())
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Text(routineLabel)
            Text(WorkoutDisplay.historySummary(steps: record.steps, totalSets: record.totalSets))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
