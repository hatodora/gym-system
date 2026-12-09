import Testing
import Foundation
@testable import RawStoneKit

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
