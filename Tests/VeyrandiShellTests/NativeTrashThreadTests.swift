#if os(iOS)
    import Foundation
    import Testing

    @testable import VeyrandiUI

    struct NativeTrashThreadTests {
        private func loops(_ count: Int) -> [NativeTrashThread.Loop] {
            (0..<count).map { .init(id: UUID(), timeLeft: Double($0) / 10) }
        }

        @Test func aRestoredRecordReturnsAndTheOthersKeepTheirPlaces() {
            let loops = loops(3)
            var thread = NativeTrashThread(loops)
            thread.update([loops[0], loops[2]], restored: [loops[1].id])
            #expect(thread.loops == loops)
            #expect(thread.pulls == [1, 0, 1])
            thread.update([loops[2]], restored: [loops[0].id])
            #expect(thread.pulls == [0, 0, 1])
            thread.update([], restored: [loops[2].id])
            #expect(thread.pulls == [0, 0, 0])
        }

        @Test func anExpiredRecordLeavesWithNoReturn() {
            let loops = loops(2)
            var thread = NativeTrashThread(loops)
            thread.update([loops[0]], restored: [])
            #expect(thread == NativeTrashThread([loops[0]]))
        }

        @Test func aNewRemovalDrawsTheThreadAgain() {
            let loops = loops(3)
            var thread = NativeTrashThread([loops[1], loops[2]])
            thread.update([loops[2]], restored: [loops[1].id])
            thread.update([loops[0], loops[2]], restored: [])
            #expect(thread == NativeTrashThread([loops[0], loops[2]]))
        }

        @Test func waitingRecordsShowAfterEachVisibleLoopReturns() {
            let loops = loops(NativeTrashThread.room + 1)
            let shown = loops.dropLast()
            var thread = NativeTrashThread(loops)
            thread.update(Array(loops.dropFirst()), restored: [loops[0].id])
            #expect(thread.pulls == [0] + Array(repeating: 1, count: NativeTrashThread.room - 1))
            thread.update([loops[NativeTrashThread.room]], restored: Set(shown.map(\.id)))
            #expect(thread == NativeTrashThread([loops[NativeTrashThread.room]]))
        }
    }
#endif
