import Testing
import Foundation
@testable import RawStoneKit

@Test func estimatedMinutesMatchesWebFormula() {
    #expect(WorkoutMath.estimatedMinutes(exercises: DefaultData.exercises(for: .upper), sets: 3) == 27)
    #expect(WorkoutMath.estimatedMinutes(exercises: DefaultData.exercises(for: .recovery), sets: 1) == 8)
    #expect(WorkoutMath.estimatedMinutes(exercises: [], sets: 3) == 0)
}
