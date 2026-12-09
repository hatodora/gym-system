import SwiftUI
import SwiftData
import RawStoneKit

/// メニューの編集。保存するのは表示中のメニューだけ（Web 版のマスター設定と同じ）。
struct RoutineEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var key: RoutineKey
    @State private var sets = 3
    @State private var exercises: [Exercise] = []
    /// 読み込んだときの内容。変更があるかどうかの比較に使う。
    @State private var savedSets = 3
    @State private var savedExercises: [Exercise] = []
    @State private var hasLoaded = false
    @State private var loadError: String?

    @State private var path: [UUID] = []
    @State private var editMode = EditMode.inactive
    /// 変更を捨てて切り替えるか確認している、切り替え先のメニュー。
    @State private var pendingKey: RoutineKey?
    @State private var isConfirmingCancel = false
    @State private var isShowingSaveError = false

    init(initialKey: RoutineKey) {
        _key = State(initialValue: initialKey)
    }

    private var hasChanges: Bool {
        sets != savedSets || exercises != savedExercises
    }

    private var isReordering: Bool { editMode.isEditing }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    routinePicker
                }

                Section {
                    setsRow
                }

                Section {
                    if let loadError {
                        Label(loadError, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.secondary)
                    } else {
                        if exercises.isEmpty {
                            Text("種目がありません")
                                .foregroundStyle(.secondary)
                        }
                        ForEach(exercises) { exercise in
                            NavigationLink(value: exercise.id) {
                                EditorExerciseRow(exercise: exercise)
                            }
                        }
                        .onDelete { exercises.remove(atOffsets: $0) }
                        .onMove { exercises.move(fromOffsets: $0, toOffset: $1) }

                        if !isReordering {
                            Button("種目を追加", systemImage: "plus") {
                                let added = Exercise.newDraft()
                                exercises.append(added)
                                path.append(added.id)
                            }
                        }
                    }
                } header: {
                    exercisesHeader
                } footer: {
                    if !exercises.isEmpty && !isReordering {
                        Text("左にスワイプすると削除できます。")
                    }
                }
            }
            .environment(\.editMode, $editMode)
            .navigationTitle("メニューの編集")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: UUID.self) { id in
                if let index = exercises.firstIndex(where: { $0.id == id }) {
                    ExerciseFormView(exercise: $exercises[index])
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") {
                        if hasChanges {
                            isConfirmingCancel = true
                        } else {
                            dismiss()
                        }
                    }
                    .confirmationDialog(
                        "保存していない変更があります",
                        isPresented: $isConfirmingCancel,
                        titleVisibility: .visible
                    ) {
                        Button("変更を破棄", role: .destructive) { dismiss() }
                        Button("編集を続ける", role: .cancel) {}
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(loadError != nil)
                }
            }
            .alert("保存できませんでした", isPresented: $isShowingSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("もう一度お試しください。")
            }
        }
        // 変更があるときは、下にスワイプしてうっかり閉じないようにする。
        .interactiveDismissDisabled(hasChanges)
        .onAppear {
            guard !hasLoaded else { return }
            hasLoaded = true
            load(key)
        }
    }

    // MARK: 部品

    /// 文字が大きいときは4つ並べると読めないので、メニューから選ぶ形にする。
    @ViewBuilder
    private var routinePicker: some View {
        let picker = Picker("メニュー", selection: keySelection) {
            ForEach(RoutineKey.allCases, id: \.self) { key in
                Text(key.label).tag(key)
            }
        }
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                picker.pickerStyle(.menu)
            } else {
                picker
                    .pickerStyle(.segmented)
                    .labelsHidden()
            }
        }
        .confirmationDialog(
            "保存していない変更があります",
            isPresented: isConfirmingSwitch,
            titleVisibility: .visible,
            presenting: pendingKey
        ) { next in
            Button("変更を破棄して\(next.label)へ", role: .destructive) { load(next) }
            Button("編集を続ける", role: .cancel) {}
        } message: { _ in
            Text("\(key.label)の変更は保存されません。")
        }
    }

    /// 文字が大きいときは、見出しと数・ボタンを縦に分ける（今日の画面と同じ）。
    @ViewBuilder
    private var setsRow: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                Text("基本セット数")
                HStack {
                    Text("\(sets)セット")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Stepper("基本セット数", value: $sets, in: 1...5)
                        .labelsHidden()
                }
            }
        } else {
            Stepper(value: $sets, in: 1...5) {
                LabeledContent("基本セット数", value: "\(sets)セット")
            }
        }
    }

    private var exercisesHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("種目")
            Spacer()
            if exercises.count > 1 {
                Button(isReordering ? "完了" : "並べ替え") {
                    editMode = isReordering ? .inactive : .active
                }
                .font(.subheadline)
                .textCase(nil)
            }
        }
    }

    // MARK: 動き

    /// 切り替えようとしたとき、変更があればいったん確認に回す。
    private var keySelection: Binding<RoutineKey> {
        Binding(
            get: { key },
            set: { next in
                guard next != key else { return }
                if hasChanges {
                    pendingKey = next
                } else {
                    load(next)
                }
            }
        )
    }

    private var isConfirmingSwitch: Binding<Bool> {
        Binding(
            get: { pendingKey != nil },
            set: { if !$0 { pendingKey = nil } }
        )
    }

    private func load(_ next: RoutineKey) {
        key = next
        pendingKey = nil
        editMode = .inactive
        path = []
        do {
            let routine = try RoutineStore.routine(next, in: context)
            exercises = RoutineStore.exercises(of: routine)
            sets = min(max(routine.defaultSets, 1), 5)
            loadError = nil
        } catch {
            exercises = []
            sets = 3
            loadError = "メニューを読み込めませんでした"
        }
        savedExercises = exercises
        savedSets = sets
    }

    private func save() {
        do {
            let routine = try RoutineStore.routine(key, in: context)
            try RoutineStore.replace(routine, exercises: exercises, defaultSets: sets, in: context)
            dismiss()
        } catch {
            isShowingSaveError = true
        }
    }
}

/// 一覧の1行。保存されるときの値（空の名前は「名称未設定」など）で見せる。
private struct EditorExerciseRow: View {
    let exercise: Exercise

    var body: some View {
        let shown = exercise.sanitized()
        VStack(alignment: .leading, spacing: 2) {
            Text(shown.name)
            Text("\(WorkoutDisplay.valueText(shown.goal, kind: shown.kind))・休憩\(shown.restSeconds)秒")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}
