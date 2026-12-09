import SwiftUI
import SwiftData
import RawStoneKit

/// 最初の画面。曜日ごとのメニューを見て、セット数を決めてスタートする。
struct TodayView: View {
    let session: WorkoutSession

    @Environment(\.modelContext) private var context
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query(sort: \WorkoutSessionRecord.date, order: .reverse) private var sessions: [WorkoutSessionRecord]

    @State private var now = Date.now
    @State private var selectedWeekday = Calendar.current.component(.weekday, from: .now) - 1
    /// 表示中の種目。並べ替えはここだけに反映し、保存しない。
    @State private var exercises: [Exercise] = []
    @State private var sets = 3
    @State private var loadError: String?
    @State private var editMode = EditMode.inactive
    @State private var isShowingHistory = false
    @State private var isShowingEditor = false

    private var isReordering: Bool { editMode.isEditing }

    private var todayWeekday: Int { calendar.component(.weekday, from: now) - 1 }
    private var routineKey: RoutineKey { DefaultData.weeklySchedule[selectedWeekday] }
    private var streak: Int { Streak.current(sessionDates: sessions.map(\.date), today: now, calendar: calendar) }

    private var dayTitle: String {
        selectedWeekday == todayWeekday ? "今日" : "\(DayPicker.shortNames[selectedWeekday])曜日"
    }

    var body: some View {
        List {
            Section {
                DayPicker(selection: $selectedWeekday, today: todayWeekday)
                    .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
            }

            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(routineKey.label)
                        .font(.title2.bold())
                    Text("ターゲット: \(routineKey.target)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)

                setsRow
            }

            Section {
                if let loadError {
                    Label(loadError, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.secondary)
                } else if exercises.isEmpty {
                    Text("種目がありません")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(exercises) { exercise in
                        ExerciseRow(exercise: exercise)
                    }
                    .onMove { exercises.move(fromOffsets: $0, toOffset: $1) }
                }
            } header: {
                exercisesHeader
            } footer: {
                if isReordering {
                    Text("並べ替えは今回だけで、保存されません。")
                }
            }
        }
        .environment(\.editMode, $editMode)
        .navigationTitle(dayTitle)
        .toolbar {
            if streak > 0 {
                ToolbarItem(placement: .topBarLeading) {
                    Label("\(streak)日", systemImage: "flame")
                        .labelStyle(.titleAndIcon)
                        .foregroundStyle(.secondary)
                        .fixedSize()
                        .accessibilityLabel("連続 \(streak)日")
                }
                // 押せるものではないので、ボタンに見えるガラスの背景は付けない。
                .sharedBackgroundVisibility(.hidden)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("メニューを編集", systemImage: "slider.horizontal.3") {
                    isShowingEditor = true
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("履歴", systemImage: "clock.arrow.circlepath") {
                    isShowingHistory = true
                }
            }
        }
        .sheet(isPresented: $isShowingHistory) {
            HistoryView()
        }
        // 編集を閉じたら、保存されたかもしれないので読み直す。
        .sheet(isPresented: $isShowingEditor, onDismiss: reload) {
            RoutineEditorView(initialKey: routineKey)
        }
        .safeAreaInset(edge: .bottom) {
            startBar
        }
        .onChange(of: selectedWeekday, initial: true) { reload() }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            now = .now
        }
    }

    /// 種目一覧の見出し。文字が大きいときは1行に収まらないので縦に並べる。
    private var exercisesHeader: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        return layout {
            Text("種目")
            if !exercises.isEmpty {
                Text("予想: 約\(WorkoutMath.estimatedMinutes(exercises: exercises, sets: sets))分")
            }
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer()
            }
            if exercises.count > 1 {
                Button(isReordering ? "完了" : "並べ替え") {
                    editMode = isReordering ? .inactive : .active
                }
                .font(.subheadline)
                .textCase(nil)
            }
        }
    }

    /// 文字が大きいときは、見出しと数・ボタンを縦に分けて、単語の途中で折り返さないようにする。
    @ViewBuilder
    private var setsRow: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                Text("セット数")
                HStack {
                    Text("\(sets)セット")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Stepper("セット数", value: $sets, in: 1...5)
                        .labelsHidden()
                }
            }
        } else {
            Stepper(value: $sets, in: 1...5) {
                LabeledContent("セット数", value: "\(sets)セット")
            }
        }
    }

    private var startBar: some View {
        VStack(spacing: 8) {
            Button {
                editMode = .inactive
                _ = session.start(routineKey: routineKey, exercises: exercises, sets: sets)
            } label: {
                Label("スタート", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(exercises.isEmpty)
            // 画面の下に固定しているので、文字が大きすぎて一覧が見えなくならないよう上限を決める。
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .accessibilityShowsLargeContentViewer()

            if exercises.isEmpty && loadError == nil {
                Text("メニューが空です。編集から種目を追加してください")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(.bar)
    }

    /// 選んだ曜日のメニューを読み直す。並べ替えとセット数はメニューの初期値に戻る。
    private func reload() {
        editMode = .inactive
        do {
            let routine = try RoutineStore.routine(routineKey, in: context)
            exercises = RoutineStore.exercises(of: routine)
            sets = routine.defaultSets
            loadError = nil
        } catch {
            exercises = []
            loadError = "メニューを読み込めませんでした"
        }
    }
}
