import Testing
@testable import VeyrandiUI

struct NativeChangeBridgeTests {
    @Test func theStepsLeadFromTheFirstTotalToTheLastTotal() {
        let bridge = NativeChangeBridge(first: 100, changes: [40, -20], last: 120)
        #expect(bridge.levels == [0, 1, 0.5])
    }

    @Test func smallChangesFoldIntoOneStepThatEndsOnTheLastTotal() {
        let bridge = NativeChangeBridge(first: 100, changes: [60, -30, 10, 10, 10, -5, 5], last: 160)
        #expect(bridge.count == NativeChangeBridge.limit)
        #expect(bridge.levels.first == 0)
        #expect(bridge.levels.last == 1)
    }

    @Test func aGapBetweenTheStepsAndTheLastTotalGetsItsOwnStep() {
        #expect(NativeChangeBridge.closing([7.5], first: 15, last: 17.5) == [7.5, -5])
        #expect(NativeChangeBridge.closing([40, -20], first: 100, last: 120) == [40, -20])
        #expect(NativeChangeBridge.closing([0.1, 0.2], first: 0, last: 0.3) == [0.1, 0.2])
    }

    @Test func aChangeOfZeroIsALevelLine() {
        #expect(NativeChangeBridge(first: 50, changes: [], last: 50).levels == [0.5])
    }

    @Test func theTurnFoldsTheOldStepsThenWalksTheNewSteps() {
        let old = NativeChangeBridge(first: 100, changes: [40, -20], last: 120)
        let new = NativeChangeBridge(first: 10, changes: [-5, 15], last: 20)
        let start = NativeChangeBridge.frame(from: old, to: new, time: 0)
        #expect(start.levels == old.levels)
        #expect(start.bead == 1)
        let flat = NativeChangeBridge.frame(from: old, to: new, time: NativeChangeBridge.flat)
        #expect(flat.isNew)
        #expect(Set(flat.levels) == [new.levels[0]])
        #expect(flat.bead == 0)
        let end = NativeChangeBridge.frame(from: old, to: new, time: 1)
        #expect(end.levels == new.levels)
        #expect(end.bead == 1)
    }

    @Test func aStepThatTheWalkDidNotReachStaysFlat() {
        let new = NativeChangeBridge(first: 0, changes: [10, 10, -20], last: 0)
        let time = NativeChangeBridge.flat + (1 - NativeChangeBridge.flat) / 2
        let half = NativeChangeBridge.frame(from: new, to: new, time: time).levels
        #expect(half[1] == new.levels[1])
        #expect(half[2] == half[3])
        #expect(half[2] > half[1])
        #expect(half[2] < new.levels[2])
    }
}
