# Sprint 1：ワークアウト機能のネイティブ移植 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 今の Web 版 Workout Master のワークアウト機能を、iOS ネイティブアプリ「Raw Stone」（SwiftUI + SwiftData）として作り直し、本人の iPhone で動かす。

**Architecture:** 画面に依存しない計算（種目・初期データ・時刻ベースのタイマー・進行の状態遷移・ストリーク計算）はローカル Swift パッケージ `RawStoneKit` にまとめ、`swift test` で高速にテストする。アプリ本体 `RawStone` は SwiftData での保存、`@Observable` の進行コントローラ、SwiftUI の画面を持つ。Xcode プロジェクトは XcodeGen の `project.yml` から生成し、`.xcodeproj` はコミットしない。

**Tech Stack:** Swift 6 / SwiftUI / SwiftData / Swift Testing / UserNotifications / AVFoundation / XcodeGen（開発時のみ）

**Spec:** `docs/superpowers/specs/2026-12-06-native-ios-migration-design.md`（6章がこのスプリントの範囲）

## Global Constraints

- 最低対応 OS：iOS 27.0。iPhone のみ（`TARGETED_DEVICE_FAMILY = 1`）、縦向きのみ
- アプリ名（表示名）：`Raw Stone`。Bundle ID：`dev.rawstone.RawStone`（Apple に登録済みと言われたら末尾に文字を足し、そのことを報告する）
- 0円で作る：有料サービス・有料 API を使わない。外部ライブラリは実行時に使わない（XcodeGen は開発ツールとしてのみ）
- データは iPhone の中だけ（SwiftData）。ログイン・クラウド同期・通信はなし（YouTube の検索ページを Safari で開く操作だけは例外）
- UI は Apple HIG を最優先：色はシステムカラーとアクセントカラー1色だけ、グラデーション・影は禁止、アイコンは SF Symbols のみ（絵文字禁止）、Dynamic Type 対応、ライト／ダーク対応、動きは状態変化・遷移・操作への反応だけ、「視差効果を減らす」を尊重
- 画面の文言は日本語。メニュー名・対象部位・種目名・コツの文言は `src/data/constants.js` と `src/components/SetupScreen.js` からそのまま写す
- Web 版（`src/` 以下）は変更しない（完成まで使い続けるため）
- 署名は無料の Apple ID（Personal Team）。チーム ID は `ios/Config/Signing.xcconfig`（git 管理外）にだけ書く

## Review Focus

1. **アプリを閉じる・画面ロックしたまま休憩が終わる** → 戻ったときに次の種目へちょうど1つだけ進んでおり、休憩終了は通知で知らされている（Task 3, Task 6 にテスト）
2. **日付の境目**（深夜0時をまたぐ、同じ日に2回保存、1日空く）→ ストリークが正しく数えられ、途切れる（Task 4 にテスト）
3. **種目が0件のメニュー** → スタートできず、理由が画面に出る（Task 3, Task 7 にテスト）
4. **編集画面での不正な入力**（空の名前、目標0、休憩がマイナス）→ 安全な値に直して保存される（Task 1, Task 5 にテスト）
5. **ワークアウトを途中でやめたい** → 確認のうえ中止でき、記録は残らない（Task 6 にテスト）

---

## ファイル構成

```
.gitignore                                   (変更) iOS の生成物・署名設定を追加
CLAUDE.md                                    (変更) SwiftUI 向けのルールを追加（Task 11）
ios/
  project.yml                                XcodeGen の定義
  Config/Signing.example.xcconfig            署名設定のひな形（コミットする）
  Config/Signing.xcconfig                    本人のチーム ID（git 管理外）
  RawStoneKit/
    Package.swift
    Sources/RawStoneKit/
      Exercise.swift          種目・メニュー種別・入力の正規化
      DefaultData.swift       曜日の割り当て・初期メニュー（Web 版の constants.js を移植）
      WorkoutMath.swift       予想時間の計算
      CountdownTimer.swift    時刻ベースのタイマー
      WorkoutEngine.swift     種目・セット・休憩の進行（状態遷移）
      Streak.swift            ストリーク計算
    Tests/RawStoneKitTests/   上記それぞれのテスト
  RawStone/
    App/RawStoneApp.swift, RootView.swift
    Persistence/Schema.swift, RoutineStore.swift
    Workout/WorkoutSession.swift, RestNotifier.swift, CompletionSound.swift,
            WorkoutFlowView.swift, ActiveStepView.swift, RestView.swift, TimerRing.swift, SummaryView.swift
    Today/TodayView.swift, DayPicker.swift, ExerciseRow.swift
    History/HistoryView.swift
    Editor/RoutineEditorView.swift, ExerciseFormView.swift
    Resources/Assets.xcassets（AccentColor, AppIcon）
  RawStoneTests/
    PersistenceTests.swift, WorkoutSessionTests.swift
```

共通コマンド（以降の手順で使う）：
- パッケージのテスト：`swift test --package-path ios/RawStoneKit`
- アプリのテスト：`cd ios && xcodegen generate && xcodebuild test -project RawStone.xcodeproj -scheme RawStone -destination "$SIM" -quiet`
  - `$SIM` は Task 0 で決める（例：`platform=iOS Simulator,name=iPhone 17`）

---

### Task 0: 開発環境の準備（本人の作業を含む）

**Files:** なし

- [ ] **Step 1: 本人に Xcode のインストールを依頼する**
  App Store から最新の Xcode（iOS 27 SDK 入り）を入れ、一度起動して追加コンポーネントと iOS シミュレーターを入れてもらう。Apple ID でのサインインが必要なので、実装者は代行しない。

- [ ] **Step 2: 確認**
  Run: `xcodebuild -version && xcrun simctl list runtimes | grep iOS`
  Expected: Xcode のバージョンが表示され、iOS 27.x のランタイムがある。
  `xcode-select` が CommandLineTools を指していてエラーになる場合は、本人に `sudo xcode-select -s /Applications/Xcode.app` の実行を依頼する（パスワードが必要）。

- [ ] **Step 3: XcodeGen を入れる**
  Run: `brew install xcodegen && xcodegen --version`
  Expected: バージョンが表示される。

- [ ] **Step 4: テストで使うシミュレーターを決める**
  Run: `xcrun simctl list devices available | grep iPhone`
  一覧から iOS 27 の iPhone を1つ選び、`SIM="platform=iOS Simulator,name=<選んだ名前>"` として以降で使う。選んだ名前は Task 1 のコミットメッセージに残す。

---

### Task 1: リポジトリの準備と、種目・初期データ

**Files:**
- Modify: `.gitignore`
- Create: `ios/RawStoneKit/Package.swift`
- Create: `ios/RawStoneKit/Sources/RawStoneKit/Exercise.swift`, `DefaultData.swift`
- Test: `ios/RawStoneKit/Tests/RawStoneKitTests/ExerciseTests.swift`, `DefaultDataTests.swift`

**Interfaces:**
- Produces:
  - `public enum ExerciseKind: String, Codable, Sendable { case reps, time }`
  - `public struct Exercise: Identifiable, Hashable, Codable, Sendable { var id: UUID; var name: String; var kind: ExerciseKind; var goal: Int; var restSeconds: Int; var tips: String }`、`init(id: UUID = UUID(), name: String, kind: ExerciseKind, goal: Int, restSeconds: Int, tips: String = "")`、`func sanitized() -> Exercise`
  - `public enum RoutineKey: String, Codable, CaseIterable, Sendable { case upper, lower, hiit, recovery }`（`allCases` の順＝編集画面のタブの順）、`var label: String`、`var target: String`
  - `public enum DefaultData { static let weeklySchedule: [RoutineKey]; static func routineKey(for date: Date, calendar: Calendar = .current) -> RoutineKey; static func exercises(for key: RoutineKey) -> [Exercise]; static func defaultSets(for key: RoutineKey) -> Int }`

- [ ] **Step 1: git での管理を始める**
  本人が本計画を承認したことで、git の開始とコミットは了承済みとする。
  Run: `cd /Users/matsumotohayato/gym-system && git init && git checkout -b sprint1-native-port`
  `.gitignore` の末尾に次を追加：
  ```
  # iOS
  ios/RawStone.xcodeproj/
  ios/Config/Signing.xcconfig
  ios/RawStoneKit/.build/
  ios/**/xcuserdata/
  DerivedData/
  ```
  既存の Web 版ファイルを最初のコミットにする：`git add -A && git commit -m "chore: start tracking Workout Master web app"`（`.env.local` は既存の `.gitignore` で除外されていることを `git status` で確認してからコミットする）

- [ ] **Step 2: パッケージのひな形を作る**
  `Package.swift`：swift-tools-version 6.0、`name: "RawStoneKit"`、`platforms: [.iOS("27.0"), .macOS("15.0")]`（macOS は `swift test` をこの Mac で動かすため）、ライブラリ `RawStoneKit`、テストターゲット `RawStoneKitTests`。

- [ ] **Step 3: 失敗するテストを書く**

```swift
import Testing
import Foundation
@testable import RawStoneKit

@Test func sanitizedFixesInvalidInput() {
    let raw = Exercise(name: "   ", kind: .reps, goal: 0, restSeconds: -10)
    let fixed = raw.sanitized()
    #expect(fixed.name == "名称未設定")
    #expect(fixed.goal == 1)
    #expect(fixed.restSeconds == 0)
    #expect(Exercise(name: "  腕立て ", kind: .reps, goal: -5, restSeconds: 30).sanitized().name == "腕立て")
    #expect(Exercise(name: "x", kind: .reps, goal: -5, restSeconds: 30).sanitized().goal == 1)
}

@Test func routineLabelsMatchWebVersion() {
    #expect(RoutineKey.allCases == [.upper, .lower, .hiit, .recovery])
    #expect(RoutineKey.upper.label == "上半身 A")
    #expect(RoutineKey.lower.label == "下半身 B")
    #expect(RoutineKey.hiit.label == "HIIT")
    #expect(RoutineKey.recovery.label == "リカバリー")
    #expect(RoutineKey.upper.target == "胸・肩・腕")
    #expect(RoutineKey.lower.target == "脚・臀部")
    #expect(RoutineKey.hiit.target == "心肺機能")
    #expect(RoutineKey.recovery.target == "回復・調整")
}

@Test func weeklyScheduleStartsOnSunday() {
    #expect(DefaultData.weeklySchedule == [.recovery, .upper, .lower, .recovery, .upper, .lower, .hiit])
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    let sunday = cal.date(from: DateComponents(year: 2026, month: 12, day: 6, hour: 9))!
    let saturday = cal.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 9))!
    #expect(DefaultData.routineKey(for: sunday, calendar: cal) == .recovery)
    #expect(DefaultData.routineKey(for: saturday, calendar: cal) == .hiit)
}

@Test func defaultMenusMatchWebVersion() {
    let upper = DefaultData.exercises(for: .upper)
    #expect(upper.map(\.name) == ["デクライン・プッシュアップ", "ワイド・プッシュアップ", "ディップス (椅子)", "ドアフレーム・ロウ", "腹筋サーキット"])
    #expect(upper[0].goal == 15 && upper[0].restSeconds == 60 && upper[0].kind == .reps)
    #expect(upper[0].tips == "鎖骨が床につくイメージで深く。")
    let hiit = DefaultData.exercises(for: .hiit)
    #expect(hiit[1].name == "マウンテン・クライマー" && hiit[1].kind == .time && hiit[1].goal == 30)
    #expect(DefaultData.exercises(for: .recovery).map(\.goal) == [300, 60])
    #expect(DefaultData.exercises(for: .lower).count == 3)
    #expect(RoutineKey.allCases.map { DefaultData.defaultSets(for: $0) } == [3, 3, 5, 1])
}
```

- [ ] **Step 4: 失敗を確認**
  Run: `swift test --package-path ios/RawStoneKit`
  Expected: コンパイルエラー（`Exercise` などが未定義）
  ※ テスト内で `mutating` なメソッドの戻り値を確かめるときは、いったん `let` に入れてから `#expect` に渡す（以降のタスクも同じ）

- [ ] **Step 5: 実装する**
  - `Exercise.sanitized()`：名前は前後の空白を削り、空なら `"名称未設定"`。`goal` は1以上、`restSeconds` は0以上にする
  - `DefaultData`：`src/data/constants.js` の `SCHEDULE`・`DEFAULT_PRESETS`・`DEFAULT_SETS` を全種目そのまま写す（`type` → `kind`、`rest` → `restSeconds`）
  - `routineKey(for:calendar:)`：`calendar.component(.weekday, from:) - 1` を `weeklySchedule` の添字に使う（1＝日曜）

- [ ] **Step 6: 通ることを確認**
  Run: `swift test --package-path ios/RawStoneKit`
  Expected: 4 tests passed

- [ ] **Step 7: コミット**
  ```bash
  git add .gitignore ios/RawStoneKit
  git commit -m "feat(ios): add RawStoneKit with exercises and default menus"
  ```

---

### Task 2: 時刻ベースのタイマー

**Files:**
- Create: `ios/RawStoneKit/Sources/RawStoneKit/CountdownTimer.swift`
- Test: `ios/RawStoneKit/Tests/RawStoneKitTests/CountdownTimerTests.swift`

**Interfaces:**
- Produces: `public struct CountdownTimer: Equatable, Sendable`
  - `init(duration: TimeInterval)`（作った時点では止まっている）
  - `private(set) var duration: TimeInterval`、`let initialDuration: TimeInterval`、`private(set) var isRunning: Bool`
  - `mutating func start(at: Date)`、`mutating func pause(at: Date)`
  - `func remaining(at: Date) -> TimeInterval`（0未満にならない）
  - `func isFinished(at: Date) -> Bool`
  - `mutating func extend(by seconds: TimeInterval)`（`duration` を延ばす）
  - `func ringTotal(at: Date) -> TimeInterval`（＝`max(initialDuration, remaining(at:))`。円の表示用。Web 版の `max(total, newVal)` と同じ見え方）

- [ ] **Step 1: 失敗するテストを書く**

```swift
@Test func countsDownFromStartTime() {
    let t0 = Date(timeIntervalSince1970: 1_000)
    var timer = CountdownTimer(duration: 30)
    #expect(timer.remaining(at: t0) == 30)
    #expect(!timer.isRunning)
    timer.start(at: t0)
    #expect(timer.remaining(at: t0 + 10) == 20)
    #expect(timer.remaining(at: t0 + 3_600) == 0)      // 長時間裏に回っていても0で止まる
    #expect(timer.isFinished(at: t0 + 30))
    #expect(!timer.isFinished(at: t0 + 29))
}

@Test func pauseKeepsRemainingTime() {
    let t0 = Date(timeIntervalSince1970: 1_000)
    var timer = CountdownTimer(duration: 60)
    timer.start(at: t0)
    timer.pause(at: t0 + 15)
    #expect(timer.remaining(at: t0 + 500) == 45)        // 止めている間は減らない
    timer.start(at: t0 + 500)
    #expect(timer.remaining(at: t0 + 510) == 35)
}

@Test func extendAddsTimeAndRingTotalNeverShrinks() {
    let t0 = Date(timeIntervalSince1970: 1_000)
    var rest = CountdownTimer(duration: 60)
    rest.start(at: t0)
    rest.extend(by: 10)
    #expect(rest.remaining(at: t0 + 50) == 20)
    #expect(rest.ringTotal(at: t0 + 50) == 60)
    var early = CountdownTimer(duration: 60)
    early.start(at: t0)
    early.extend(by: 10)
    #expect(early.remaining(at: t0 + 5) == 65)
    #expect(early.ringTotal(at: t0 + 5) == 65)
}
```

- [ ] **Step 2: 失敗を確認** — Run: `swift test --package-path ios/RawStoneKit` / Expected: コンパイルエラー
- [ ] **Step 3: 実装する** — 「止めるまでに経過した秒数の合計」と「動かし始めた時刻」を持ち、残りはそこから計算する。1秒ごとに数を減らす方式は使わない
- [ ] **Step 4: 通ることを確認** — Expected: 全テスト通過
- [ ] **Step 5: コミット** — `git commit -m "feat(ios): add date-based CountdownTimer"`（対象ファイルを `git add`）

---

### Task 3: ワークアウトの進行（状態遷移）

**Files:**
- Create: `ios/RawStoneKit/Sources/RawStoneKit/WorkoutEngine.swift`
- Test: `ios/RawStoneKit/Tests/RawStoneKitTests/WorkoutEngineTests.swift`

**Interfaces:**
- Consumes: `Exercise`、`CountdownTimer`（Task 1, 2）
- Produces:
  - `public struct CompletedStep: Codable, Hashable, Sendable { var name: String; var set: Int; var value: Int; var kind: ExerciseKind }`
  - `public struct WorkoutEngine: Sendable`
    - `enum Phase: Equatable, Sendable { case active, resting, finished }`
    - `enum StartError: Error, Equatable { case emptyMenu }`
    - `enum TickEvent: Equatable, Sendable { case none, stepTimerEnded, restEnded }`
    - `init(exercises: [Exercise], totalSets: Int) throws(StartError)`（`totalSets` は 1...5 に収める）
    - `let exercises: [Exercise]`、`let totalSets: Int`
    - `private(set) var phase: Phase`、`stepIndex: Int`、`currentSet: Int`（1始まり）
    - `private(set) var stepTimer: CountdownTimer?`（時間型の種目のときだけ。その種目に入るたびに `goal` 秒で作り直す）
    - `private(set) var restTimer: CountdownTimer?`（休憩中だけ）
    - `private(set) var completed: [CompletedStep]`
    - `var currentExercise: Exercise?`（`finished` なら nil）
    - `var nextLabel: String`、`var restNextLabel: String`
    - `mutating func toggleStepTimer(at: Date)`、`finishCurrentStep(at: Date)`、`addRest(seconds: Int)`、`skipRest()`
    - `mutating func tick(at: Date) -> TickEvent`

進行のルール（Web 版 `src/hooks/useWorkout.js` と同じ）：
- 「完了」を押すと `completed` に `CompletedStep(name:, set: currentSet, value: goal, kind:)` を足す。実績値は目標値と同じ
- 休憩秒数が0より大きく、かつ「最後の種目の最終セット」でなければ休憩へ。そうでなければすぐ次へ
- 次へ：次の種目があればそこへ。なければ次のセットの最初の種目へ。最終セットなら `finished`
- `nextLabel`：次の種目があればその名前、なければ（次のセットがあれば）`"次のセットへ"`、最終なら `"完了"`
- `restNextLabel`：次の種目があればその名前、なければ（次のセットがあれば）最初の種目名、最終なら `"完了"`
- 休憩は始めた時点で動いている。`tick` で休憩が終わっていたら次へ進め、`.restEnded` を返す（何時間たっていても進むのは1つだけ）
- 時間型のタイマーが0になったら止めて `.stepTimerEnded` を1回だけ返す。自動では次へ進まない

- [ ] **Step 1: 失敗するテストを書く**

```swift
private let a = Exercise(name: "A", kind: .reps, goal: 15, restSeconds: 60)
private let b = Exercise(name: "B", kind: .time, goal: 30, restSeconds: 0)
private let c = Exercise(name: "C", kind: .reps, goal: 10, restSeconds: 90)
private let t0 = Date(timeIntervalSince1970: 1_000)

@Test func emptyMenuCannotStart() {
    #expect(throws: WorkoutEngine.StartError.emptyMenu) { try WorkoutEngine(exercises: [], totalSets: 3) }
}

@Test func setsAreClampedToOneThroughFive() throws {
    #expect(try WorkoutEngine(exercises: [a], totalSets: 0).totalSets == 1)
    #expect(try WorkoutEngine(exercises: [a], totalSets: 9).totalSets == 5)
}

@Test func restThenAutoAdvance() throws {
    var e = try WorkoutEngine(exercises: [a, b, c], totalSets: 2)
    #expect(e.phase == .active && e.stepIndex == 0 && e.currentSet == 1)
    #expect(e.nextLabel == "B")
    e.finishCurrentStep(at: t0)
    #expect(e.phase == .resting)
    #expect(e.restTimer?.remaining(at: t0) == 60)
    #expect(e.restNextLabel == "B")
    #expect(e.completed == [CompletedStep(name: "A", set: 1, value: 15, kind: .reps)])
    let early = e.tick(at: t0 + 59)
    #expect(early == .none)
    let ended = e.tick(at: t0 + 60)
    #expect(ended == .restEnded)
    #expect(e.phase == .active && e.stepIndex == 1)
    #expect(e.stepTimer?.remaining(at: t0 + 60) == 30)
    #expect(e.stepTimer?.isRunning == false)
}

@Test func longBackgroundAdvancesExactlyOneStep() throws {
    var e = try WorkoutEngine(exercises: [a, b, c], totalSets: 2)
    e.finishCurrentStep(at: t0)
    let event = e.tick(at: t0 + 3_600)
    #expect(event == .restEnded)
    #expect(e.stepIndex == 1 && e.currentSet == 1 && e.phase == .active)
}

@Test func zeroRestSkipsRestAndLastStepOfSetWrapsToNextSet() throws {
    var e = try WorkoutEngine(exercises: [a, b, c], totalSets: 2)
    e.finishCurrentStep(at: t0); _ = e.tick(at: t0 + 60)   // A → B
    e.finishCurrentStep(at: t0 + 100)                       // B（休憩0）→ すぐ C
    #expect(e.phase == .active && e.stepIndex == 2)
    #expect(e.nextLabel == "次のセットへ")
    e.finishCurrentStep(at: t0 + 110)                       // C → 休憩
    #expect(e.restNextLabel == "A")
    e.skipRest()
    #expect(e.stepIndex == 0 && e.currentSet == 2 && e.phase == .active)
}

@Test func lastStepOfLastSetFinishesWithoutRest() throws {
    var e = try WorkoutEngine(exercises: [c], totalSets: 2)
    e.finishCurrentStep(at: t0); e.skipRest()
    #expect(e.currentSet == 2 && e.nextLabel == "完了")
    e.finishCurrentStep(at: t0 + 200)
    #expect(e.phase == .finished)
    #expect(e.restTimer == nil)
    #expect(e.currentExercise == nil)
    #expect(e.completed.count == 2)
}

@Test func addRestExtendsCurrentRest() throws {
    var e = try WorkoutEngine(exercises: [a, b], totalSets: 1)
    e.finishCurrentStep(at: t0)
    e.addRest(seconds: 10)
    #expect(e.restTimer?.remaining(at: t0 + 50) == 20)
    let before = e.tick(at: t0 + 65)
    #expect(before == .none)
    let after = e.tick(at: t0 + 70)
    #expect(after == .restEnded)
}

@Test func timedStepReportsEndOnceAndWaitsForUser() throws {
    var e = try WorkoutEngine(exercises: [b, a], totalSets: 1)
    e.toggleStepTimer(at: t0)
    #expect(e.stepTimer?.isRunning == true)
    let first = e.tick(at: t0 + 30)
    #expect(first == .stepTimerEnded)
    let second = e.tick(at: t0 + 31)
    #expect(second == .none)
    #expect(e.stepTimer?.isRunning == false)
    #expect(e.phase == .active && e.stepIndex == 0)
}
```

- [ ] **Step 2: 失敗を確認** — Run: `swift test --package-path ios/RawStoneKit` / Expected: コンパイルエラー
- [ ] **Step 3: 実装する** — 上の「進行のルール」どおり。次へ進む処理は1つの private メソッドにまとめ、`tick` と `skipRest` の両方から使う（Web 版のように同じ処理を2か所に書かない）
- [ ] **Step 4: 通ることを確認** — Expected: 全テスト通過
- [ ] **Step 5: コミット** — `git commit -m "feat(ios): add WorkoutEngine state machine"`

---

### Task 4: ストリークと予想時間

**Files:**
- Create: `ios/RawStoneKit/Sources/RawStoneKit/Streak.swift`, `WorkoutMath.swift`
- Test: `ios/RawStoneKit/Tests/RawStoneKitTests/StreakTests.swift`, `WorkoutMathTests.swift`

**Interfaces:**
- Produces:
  - `public enum Streak { static func current(sessionDates: [Date], today: Date, calendar: Calendar = .current) -> Int }`
  - `public enum WorkoutMath { static func estimatedMinutes(exercises: [Exercise], sets: Int) -> Int }`

- [ ] **Step 1: 失敗するテストを書く**

```swift
private var tokyo: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Tokyo")!; return c }
private func day(_ d: Int, _ h: Int = 12, _ m: Int = 0) -> Date {
    tokyo.date(from: DateComponents(year: 2026, month: 12, day: d, hour: h, minute: m))!
}

@Test func streakCounting() {
    let today = day(10, 20)
    #expect(Streak.current(sessionDates: [], today: today, calendar: tokyo) == 0)
    #expect(Streak.current(sessionDates: [day(10)], today: today, calendar: tokyo) == 1)
    #expect(Streak.current(sessionDates: [day(9)], today: today, calendar: tokyo) == 1)   // 今日まだでも昨日までは続いている
    #expect(Streak.current(sessionDates: [day(8)], today: today, calendar: tokyo) == 0)   // 1日空いたら途切れる
    #expect(Streak.current(sessionDates: [day(10), day(9), day(8)], today: today, calendar: tokyo) == 3)
    #expect(Streak.current(sessionDates: [day(10, 7), day(10, 21)], today: today, calendar: tokyo) == 1) // 同じ日の2回は1日
    #expect(Streak.current(sessionDates: [day(9, 23, 59), day(10, 0, 1)], today: today, calendar: tokyo) == 2)
    #expect(Streak.current(sessionDates: [day(10), day(8)], today: today, calendar: tokyo) == 1)
}

@Test func estimatedMinutesMatchesWebFormula() {
    #expect(WorkoutMath.estimatedMinutes(exercises: DefaultData.exercises(for: .upper), sets: 3) == 27)
    #expect(WorkoutMath.estimatedMinutes(exercises: DefaultData.exercises(for: .recovery), sets: 1) == 8)
    #expect(WorkoutMath.estimatedMinutes(exercises: [], sets: 3) == 0)
}
```

- [ ] **Step 2: 失敗を確認** — Expected: コンパイルエラー
- [ ] **Step 3: 実装する**
  - `Streak.current`：日付を `calendar.startOfDay` で日単位にして重複を除く。今日が含まれていれば今日から、含まれず昨日が含まれていれば昨日から、1日ずつさかのぼって続く日数を数える。どちらもなければ0
  - `WorkoutMath.estimatedMinutes`：Web 版 `SetupScreen.js` と同じ式。`base = Σ(time なら goal、reps なら goal × 3)`、`ceil((base × sets + sets × 種目数 × 60) / 60)`
- [ ] **Step 4: 通ることを確認** — Expected: 全テスト通過
- [ ] **Step 5: コミット** — `git commit -m "feat(ios): add streak and duration estimate"`

---

### Task 5: アプリのプロジェクトと保存（SwiftData）

**Files:**
- Create: `ios/project.yml`, `ios/Config/Signing.example.xcconfig`, `ios/Config/Signing.xcconfig`
- Create: `ios/RawStone/App/RawStoneApp.swift`, `ios/RawStone/App/RootView.swift`（仮の中身）
- Create: `ios/RawStone/Persistence/Schema.swift`, `ios/RawStone/Persistence/RoutineStore.swift`
- Create: `ios/RawStone/Resources/Assets.xcassets`（`AccentColor`、`AppIcon` の空の枠）
- Test: `ios/RawStoneTests/PersistenceTests.swift`

**Interfaces:**
- Consumes: `RawStoneKit` の全公開型
- Produces:
  - `enum RawStoneSchemaV1: VersionedSchema`（`versionIdentifier = Schema.Version(1, 0, 0)`、models: 下の3つ）と `enum RawStoneMigrationPlan: SchemaMigrationPlan`（`schemas = [RawStoneSchemaV1.self]`、`stages = []`）。スプリント2以降でモデルを足すときの土台
  - `@Model final class RoutineRecord { @Attribute(.unique) var key: String; var defaultSets: Int; @Relationship(deleteRule: .cascade, inverse: \ExerciseRecord.routine) var exercises: [ExerciseRecord] }`
  - `@Model final class ExerciseRecord { var id: UUID; var name: String; var kindRaw: String; var goal: Int; var restSeconds: Int; var tips: String; var order: Int; var routine: RoutineRecord? }`
  - `@Model final class WorkoutSessionRecord { var date: Date; var routineKey: String; var totalSets: Int; var steps: [CompletedStep] }`（`steps` で検索条件を作らないこと）
  - `@MainActor enum RoutineStore`
    - `static func seedIfNeeded(_ context: ModelContext) throws`
    - `static func routine(_ key: RoutineKey, in context: ModelContext) throws -> RoutineRecord`
    - `static func exercises(of routine: RoutineRecord) -> [Exercise]`（`order` 順）
    - `static func replace(_ routine: RoutineRecord, exercises: [Exercise], defaultSets: Int, in context: ModelContext) throws`（各種目は `sanitized()`、`defaultSets` は 1...5 に収める）
    - `static func saveSession(routineKey: RoutineKey, totalSets: Int, steps: [CompletedStep], at date: Date, in context: ModelContext) throws`
    - `static func sessionDates(in context: ModelContext) throws -> [Date]`
  - `func makeContainer(inMemory: Bool) throws -> ModelContainer`（`Persistence/Schema.swift` に置くトップレベル関数。`RawStoneSchemaV1` のモデルと `RawStoneMigrationPlan` を使う）

- [ ] **Step 1: `project.yml` と署名設定を作る**

```yaml
name: RawStone
options:
  bundleIdPrefix: dev.rawstone
  developmentLanguage: ja
  deploymentTarget:
    iOS: "27.0"
configFiles:
  Debug: Config/Signing.xcconfig
  Release: Config/Signing.xcconfig
settings:
  base:
    SWIFT_VERSION: "6.0"
    MARKETING_VERSION: "0.1.0"
    CURRENT_PROJECT_VERSION: "1"
packages:
  RawStoneKit:
    path: RawStoneKit
targets:
  RawStone:
    type: application
    platform: iOS
    sources: [RawStone]
    dependencies:
      - package: RawStoneKit
    info:
      path: RawStone/Info.plist
      properties:
        CFBundleDisplayName: Raw Stone
        UILaunchScreen: {}
        UISupportedInterfaceOrientations: [UIInterfaceOrientationPortrait]
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: dev.rawstone.RawStone
        TARGETED_DEVICE_FAMILY: "1"
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME: AccentColor
  RawStoneTests:
    type: bundle.unit-test
    platform: iOS
    sources: [RawStoneTests]
    dependencies:
      - target: RawStone
schemes:
  RawStone:
    build:
      targets:
        RawStone: all
    test:
      targets: [RawStoneTests]
```

  `Signing.example.xcconfig` の中身：`CODE_SIGN_STYLE = Automatic` と `DEVELOPMENT_TEAM = `（空。本人が実機に入れるときに自分のチーム ID を書く）。これを `Signing.xcconfig` にコピーする。`Info.plist` は XcodeGen が生成するので手で書かない。

- [ ] **Step 2: 失敗するテストを書く**

```swift
import Testing
import SwiftData
import Foundation
import RawStoneKit
@testable import RawStone

@MainActor @Suite struct PersistenceTests {
    let context: ModelContext
    init() throws { context = ModelContext(try makeContainer(inMemory: true)) }

    @Test func seedingTwiceDoesNotDuplicate() throws {
        try RoutineStore.seedIfNeeded(context)
        try RoutineStore.seedIfNeeded(context)
        #expect(try context.fetchCount(FetchDescriptor<RoutineRecord>()) == 4)
        let upper = try RoutineStore.routine(.upper, in: context)
        #expect(RoutineStore.exercises(of: upper).map(\.name) == DefaultData.exercises(for: .upper).map(\.name))
        #expect(upper.defaultSets == 3)
    }

    @Test func replaceKeepsOrderAndSanitizes() throws {
        try RoutineStore.seedIfNeeded(context)
        let lower = try RoutineStore.routine(.lower, in: context)
        let edited = [Exercise(name: "B", kind: .time, goal: 0, restSeconds: -1), Exercise(name: "A", kind: .reps, goal: 5, restSeconds: 30)]
        try RoutineStore.replace(lower, exercises: edited, defaultSets: 9, in: context)
        let reread = RoutineStore.exercises(of: try RoutineStore.routine(.lower, in: context))
        #expect(reread.map(\.name) == ["B", "A"])
        #expect(reread[0].goal == 1 && reread[0].restSeconds == 0)
        #expect(lower.defaultSets == 5)
        #expect(try context.fetchCount(FetchDescriptor<ExerciseRecord>()) == 2 + 5 + 4 + 2) // lower 2件 + upper 5 + hiit 4 + recovery 2（古い lower の3件は消える）
    }

    @Test func savedSessionsFeedStreak() throws {
        let now = Date()
        try RoutineStore.saveSession(routineKey: .hiit, totalSets: 5,
                                     steps: [CompletedStep(name: "A", set: 1, value: 15, kind: .reps)], at: now, in: context)
        #expect(try RoutineStore.sessionDates(in: context).count == 1)
        #expect(Streak.current(sessionDates: try RoutineStore.sessionDates(in: context), today: now) == 1)
    }
}
```

- [ ] **Step 3: 失敗を確認**
  Run: `cd ios && xcodegen generate && xcodebuild test -project RawStone.xcodeproj -scheme RawStone -destination "$SIM" -quiet`
  Expected: コンパイルエラー（`RoutineStore` などが未定義）
- [ ] **Step 4: 実装する**
  - `RawStoneApp`：`makeContainer(inMemory: false)` で作ったコンテナを `.modelContainer` で渡し、起動時に `RoutineStore.seedIfNeeded` を呼ぶ。`RootView` はこの段階では「Raw Stone」と表示するだけ
  - `seedIfNeeded`：`RoutineRecord` が1件もないときだけ、`RoutineKey.allCases` の順に `DefaultData` から作る
  - `replace`：古い `ExerciseRecord` を消してから、並び順どおり `order = 0, 1, 2…` で作り直す
- [ ] **Step 5: 通ることを確認** — 同じコマンド / Expected: `** TEST SUCCEEDED **`
- [ ] **Step 6: コミット** — `git add ios/project.yml ios/Config/Signing.example.xcconfig ios/RawStone ios/RawStoneTests && git commit -m "feat(ios): add app project and SwiftData persistence"`

---

### Task 6: ワークアウト進行のコントローラ（通知・音・保存・中止）

**Files:**
- Create: `ios/RawStone/Workout/WorkoutSession.swift`, `RestNotifier.swift`, `CompletionSound.swift`
- Test: `ios/RawStoneTests/WorkoutSessionTests.swift`

**Interfaces:**
- Consumes: `WorkoutEngine`、`RoutineStore.saveSession`（Task 3, 5）
- Produces:
  - `@MainActor protocol RestNotifying { func requestAuthorizationIfNeeded() async; func schedule(at date: Date, title: String, body: String); func cancelAll() }` と、`UNUserNotificationCenter` を使う `LiveRestNotifier`
  - `@MainActor protocol CompletionFeedback { func play() }` と、`LiveCompletionSound`（AVAudioEngine で Web 版と同じ音を作る：三角波、523Hz から 880Hz へ 0.5 秒で上がり、音量 0.3 から 1 秒で減衰。音声ファイルは使わない）
  - `@MainActor @Observable final class WorkoutSession`
    - `init(now: @escaping () -> Date = Date.init, notifier: RestNotifying, feedback: CompletionFeedback)`
    - `private(set) var engine: WorkoutEngine?`、`private(set) var routineKey: RoutineKey?`、`private(set) var feedbackCount: Int`（触覚フィードバックのきっかけ。`.sensoryFeedback` の trigger に使う）
    - `func start(routineKey: RoutineKey, exercises: [Exercise], sets: Int) -> Bool`（空なら false を返し、何も始めない）
    - `func toggleStepTimer()`、`finishCurrentStep()`、`addRest(seconds: Int)`、`skipRest()`、`tick()`（`tick` の結果が `.none` 以外なら `feedback.play()` と `feedbackCount += 1`）
    - `func didEnterBackground()`：休憩中なら休憩の終了時刻に「休憩終了」／「次は: \(restNextLabel)」を、時間型タイマーが動いていればその終了時刻に「時間です」／「\(種目名) 完了」を予約する
    - `func didBecomeActive()`：予約を全部取り消してから `tick()`
    - `func abandon()`：記録せずに終了（`engine = nil`、予約を取り消す）
    - `func saveAndFinish(in context: ModelContext) throws`：`finished` のときだけ `RoutineStore.saveSession` を呼び、`engine = nil`

- [ ] **Step 1: 失敗するテストを書く**

```swift
@MainActor final class FakeNotifier: RestNotifying {
    var scheduled: [(Date, String, String)] = []; var cancelCount = 0
    func requestAuthorizationIfNeeded() async {}
    func schedule(at date: Date, title: String, body: String) { scheduled.append((date, title, body)) }
    func cancelAll() { cancelCount += 1; scheduled.removeAll() }
}
@MainActor final class FakeFeedback: CompletionFeedback { var plays = 0; func play() { plays += 1 } }

@MainActor @Suite struct WorkoutSessionTests {
    let notifier = FakeNotifier(); let feedback = FakeFeedback()
    let a = Exercise(name: "A", kind: .reps, goal: 15, restSeconds: 60)
    let b = Exercise(name: "B", kind: .reps, goal: 10, restSeconds: 0)

    @Test func emptyMenuDoesNotStart() {
        let s = WorkoutSession(notifier: notifier, feedback: feedback)
        #expect(s.start(routineKey: .upper, exercises: [], sets: 3) == false)
        #expect(s.engine == nil)
    }

    @Test func backgroundDuringRestSchedulesRestEnd() {
        var now = Date(timeIntervalSince1970: 1_000)
        let s = WorkoutSession(now: { now }, notifier: notifier, feedback: feedback)
        _ = s.start(routineKey: .upper, exercises: [a, b], sets: 1)
        s.finishCurrentStep()
        s.didEnterBackground()
        #expect(notifier.scheduled.count == 1)
        #expect(notifier.scheduled[0].0 == now + 60)
        #expect(notifier.scheduled[0].1 == "休憩終了")
        #expect(notifier.scheduled[0].2 == "次は: B")
        now += 600
        s.didBecomeActive()
        #expect(notifier.scheduled.isEmpty)
        #expect(s.engine?.stepIndex == 1 && s.engine?.phase == .active)
        #expect(feedback.plays == 1)
    }

    @Test func abandonLeavesNoRecord() throws {
        let context = ModelContext(try makeContainer(inMemory: true))
        let s = WorkoutSession(notifier: notifier, feedback: feedback)
        _ = s.start(routineKey: .upper, exercises: [a], sets: 1)
        s.abandon()
        #expect(s.engine == nil)
        #expect(try RoutineStore.sessionDates(in: context).isEmpty)
    }

    @Test func saveOnlyWhenFinished() throws {
        let context = ModelContext(try makeContainer(inMemory: true))
        let s = WorkoutSession(notifier: notifier, feedback: feedback)
        _ = s.start(routineKey: .hiit, exercises: [b], sets: 1)
        try s.saveAndFinish(in: context)                       // まだ終わっていない → 保存しない
        #expect(try RoutineStore.sessionDates(in: context).isEmpty)
        s.finishCurrentStep()
        try s.saveAndFinish(in: context)
        let records = try context.fetch(FetchDescriptor<WorkoutSessionRecord>())
        #expect(records.count == 1 && records[0].routineKey == "hiit" && records[0].steps.count == 1)
        #expect(s.engine == nil)
    }
}
```

- [ ] **Step 2: 失敗を確認** — アプリのテストコマンド / Expected: コンパイルエラー
- [ ] **Step 3: 実装する** — `start` が成功したら `Task { await notifier.requestAuthorizationIfNeeded() }` で通知の許可を求める（初回だけ OS のダイアログが出る）。`LiveRestNotifier` は `UNTimeIntervalNotificationTrigger` を使う（残り時間が1秒未満なら予約しない）
- [ ] **Step 4: 通ることを確認** — Expected: `** TEST SUCCEEDED **`
- [ ] **Step 5: コミット** — `git commit -m "feat(ios): add WorkoutSession with notifications, sound, save and abandon"`

---

### Task 7: 今日の画面とナビゲーション

**Files:**
- Create: `ios/RawStone/Today/TodayView.swift`, `DayPicker.swift`, `ExerciseRow.swift`
- Modify: `ios/RawStone/App/RootView.swift`

**Interfaces:**
- Consumes: `RoutineStore`、`DefaultData`、`WorkoutMath`、`Streak`、`WorkoutSession`
- Produces: `RootView`（`NavigationStack` の中に `TodayView`。`WorkoutSession` を `@State` で1つ持ち、`engine != nil` の間 `.fullScreenCover` で `WorkoutFlowView`（Task 8）を出す。Task 8 ができるまでは空の View で置いておく）

画面の内容（Web 版 `SetupScreen.js` の機能を HIG に沿って配置）：
- ツールバー：左にストリーク（SF Symbol `flame` ＋ 日数。0日のときは出さない）、右に履歴（`clock.arrow.circlepath`）と編集（`slider.horizontal.3`）
- 曜日の選択：日〜土の7つ（`DayPicker`）。起動時は今日。今日の曜日は選んでいなくても区別できる表示にする
- メニュー情報：「今日」または曜日名、メニュー名（`RoutineKey.label`）、ターゲット（`RoutineKey.target`）
- セット数：1〜5（初期値はそのメニューの `defaultSets`）
- 種目一覧：名前・コツ（1行で省略）・目標値と単位（回／秒）。並べ替えはその場限り（保存しない）。見出しの横に「予想: 約\(分)分」
- 「スタート」ボタン（この画面で唯一の強調ボタン）。種目が0件なら押せず、下に「メニューが空です。編集から種目を追加してください」と表示

- [ ] **Step 1: 実装する**
- [ ] **Step 2: ビルドとテストが通ることを確認** — アプリのテストコマンド / Expected: `** TEST SUCCEEDED **`
- [ ] **Step 3: シミュレーターで見た目を確認する**
  アプリを起動し、スクリーンショットで次を確かめる：曜日を切り替えると内容が変わる／セット数で予想時間が変わる／並べ替えができる／ライト・ダーク両方／文字サイズ最大（`xcrun simctl ui booted content_size extra-extra-extra-large`）で文字が切れて読めなくなっていない
- [ ] **Step 4: コミット** — `git commit -m "feat(ios): add Today screen and root navigation"`

---

### Task 8: ワークアウト中の画面

**Files:**
- Create: `ios/RawStone/Workout/WorkoutFlowView.swift`, `ActiveStepView.swift`, `RestView.swift`, `TimerRing.swift`, `SummaryView.swift`
- Modify: `ios/RawStone/App/RootView.swift`（仮の View を `WorkoutFlowView` に差し替え）

**Interfaces:**
- Consumes: `WorkoutSession`（Task 6）。`WorkoutFlowView(session: WorkoutSession)`

画面の内容（Web 版 `WorkoutScreen.js`・`RestScreen.js`・`SummaryScreen.js` と同じ機能）：
- 全体：`engine.phase` で3つの画面を切り替える。`TimelineView(.periodic(from: .now, by: 0.25))` の中で `session.tick()` を呼び、表示を更新する。`scenePhase` が `.background` になったら `didEnterBackground()`、`.active` に戻ったら `didBecomeActive()`。表示中は `UIApplication.shared.isIdleTimerDisabled = true`（閉じたら false に戻す）。`.sensoryFeedback(.success, trigger: session.feedbackCount)`
- 種目画面（`ActiveStepView`）：「セット n / N」、種目名、フォームのヘルプボタン（`questionmark.circle`。`https://www.youtube.com/results?search_query=` に「\(種目名) フォーム」を URL エンコードして付けたページを開く）、「次は: \(nextLabel)」、ポイント（コツ。空なら「フォームを意識して」）。回数型は目標回数を大きく表示して「回」、時間型は `TimerRing` と「スタート／一時停止／再開」ボタン。下に「完了して次へ」（この画面で唯一の強調ボタン）
- 休憩画面（`RestView`）：「休憩中」、「次は: \(restNextLabel)」、`TimerRing`（合計は `ringTotal`）、「+10秒」と「スキップして開始」（強調ボタンはスキップの1つだけ）
- `TimerRing`：残り時間を `mm:ss` で表示し、円で進み具合を示す。色はアクセントカラー。「視差効果を減らす」が ON のときは円の動きのアニメーションを付けない
- まとめ画面（`SummaryView`）：「お疲れ様でした」、種目名・セット番号・値の一覧、「保存してホームへ」→ `saveAndFinish` を呼んで閉じる。保存に失敗したら閉じずにエラーを表示する
- 中止：種目画面と休憩画面のツールバーに「中止」。確認ダイアログ（「ワークアウトを中止しますか？記録は保存されません。」／破壊的操作のボタン「中止する」）を出してから `abandon()`

- [ ] **Step 1: 実装する**
- [ ] **Step 2: ビルドとテストが通ることを確認** — Expected: `** TEST SUCCEEDED **`
- [ ] **Step 3: シミュレーターで通しで確認する**
  「HIIT」など短いメニューを1セットで最後まで進め、次を確かめる：休憩の自動進行と音／時間型タイマーの開始・一時停止・再開／+10秒／スキップ／中止の確認／保存後にストリークが1になる／休憩中にホームに戻って休憩時間が過ぎてから戻ると次の種目に進んでいる（通知の許可を出した状態で通知が届く）
- [ ] **Step 4: コミット** — `git commit -m "feat(ios): add workout, rest and summary screens"`

---

### Task 9: 履歴の画面

**Files:**
- Create: `ios/RawStone/History/HistoryView.swift`
- Modify: `ios/RawStone/Today/TodayView.swift`（履歴ボタンからシートで開く）

内容：`@Query(sort: \WorkoutSessionRecord.date, order: .reverse)` で新しい順に一覧。各行は日付（例「12月6日（日）」。`Date.FormatStyle` を `ja_JP` で）、メニュー名、「\(種目数)種目 × \(セット数)セット」。記録がないときは `ContentUnavailableView`（「まだ記録がありません」）。

- [ ] **Step 1: 実装する**
- [ ] **Step 2: ビルドとテストが通ることを確認** — Expected: `** TEST SUCCEEDED **`
- [ ] **Step 3: シミュレーターで、0件と数件の両方の表示を確認する**
- [ ] **Step 4: コミット** — `git commit -m "feat(ios): add workout history"`

---

### Task 10: メニューの編集画面

**Files:**
- Create: `ios/RawStone/Editor/RoutineEditorView.swift`, `ExerciseFormView.swift`
- Modify: `ios/RawStone/Today/TodayView.swift`（編集ボタンからシートで開く。閉じたら今日のメニューを読み直す）

内容（Web 版 `MasterSettingsModal.js` と同じ機能）：
- 上部の切り替え（`Picker`、`.segmented`）：`RoutineKey.allCases` の順に4つ
- 「基本セット数」：`Stepper`（1〜5）
- 種目一覧：並べ替え・スワイプで削除・「種目を追加」（追加される初期値：名前「新規種目」、回数、目標 10、休憩 30 秒、コツ空）
- 種目をタップすると `ExerciseFormView`：種目名、タイプ（回数／時間）、目標値、休憩（秒）、コツ
- ツールバー：「キャンセル」と「保存」。保存は表示中のメニューだけを `RoutineStore.replace` で保存する（Web 版と同じ）。編集中に別のメニューへ切り替えようとしたら、保存していない変更を捨ててよいか確認する
- 保存したら閉じる。`alert()` のような「保存しました」の表示は出さない

- [ ] **Step 1: 実装する**
- [ ] **Step 2: ビルドとテストが通ることを確認** — Expected: `** TEST SUCCEEDED **`
- [ ] **Step 3: シミュレーターで確認する** — 名前を空・目標を0にして保存すると「名称未設定」「1」になる／とても長い種目名でも一覧と編集画面が崩れない／全部削除して保存すると今日の画面でスタートできず理由が出る
- [ ] **Step 4: コミット** — `git commit -m "feat(ios): add routine editor"`

---

### Task 11: CLAUDE.md の更新と、仕上げの確認

**Files:**
- Modify: `CLAUDE.md`

- [ ] **Step 1: CLAUDE.md に iOS 向けのルールを足す**
  今の Web 向けの節は Web 版を残す間はそのままにし、「iOS アプリ（ios/）」の節を足す。内容：
  - UI は Apple HIG を最優先。色はシステムカラーとアクセントカラー1色、グラデーション・影は禁止
  - アイコンは SF Symbols のみ（絵文字禁止）
  - 1画面に強調ボタン（`.borderedProminent`）は原則1つ
  - Dynamic Type・ライト／ダーク・「視差効果を減らす」に対応する
  - 計算と状態遷移は `RawStoneKit` に置き、Swift Testing でテストする
  - UI 作業の完了条件：空・長文・エラーの状態、ライト／ダーク、文字サイズ最大を、シミュレーターのスクリーンショットで確認した
  - 「利用者・用途」欄を埋める：「開発者本人が、自分の生活を66日で立て直すために毎日使う iPhone アプリ」
- [ ] **Step 2: 全テストを通す**
  Run: `swift test --package-path ios/RawStoneKit && (cd ios && xcodegen generate && xcodebuild test -project RawStone.xcodeproj -scheme RawStone -destination "$SIM" -quiet)`
  Expected: 両方とも全テスト通過
- [ ] **Step 3: 設計書 6-6 の完了条件を確認する**
  シミュレーターで、ライト／ダーク、文字サイズ最大、種目0件、とても長い種目名のスクリーンショットを撮り、崩れがないことを確かめる。崩れがあれば直してから次へ
- [ ] **Step 4: 本人の iPhone に入れる手順を案内する**
  本人に、`ios/Config/Signing.xcconfig` の `DEVELOPMENT_TEAM` に自分のチーム ID を書く（Xcode の Settings → Accounts で Apple ID を追加すると表示される）→ Xcode で `ios/RawStone.xcodeproj` を開く → iPhone をつないで実行、の手順を伝える。iPhone 側では「設定 → 一般 → VPN とデバイス管理」で開発元を信頼する必要がある。無料アカウントなので7日で切れ、入れ直しが必要なことも伝える
- [ ] **Step 5: コミット** — `git commit -m "docs: add iOS rules to CLAUDE.md"`
