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

@Test func newDraftMatchesWebDefaults() {
    let draft = Exercise.newDraft()
    #expect(draft.name == "新規種目")
    #expect(draft.kind == .reps)
    #expect(draft.goal == 10)
    #expect(draft.restSeconds == 30)
    #expect(draft.tips == "")
    #expect(Exercise.newDraft().id != draft.id)
}
