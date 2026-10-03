import CostOfLifeCore
import Foundation
import Testing

struct WorkModelTests {
    @Test func validBreakReducesPaidTime() throws {
        let shift = try ShiftTiming(
            startedAt: Date(timeIntervalSince1970: 0), endedAt: Date(timeIntervalSince1970: 3600),
            unpaidBreakSeconds: 600)
        #expect(shift.paidSeconds == 3000)
    }

    @Test func breakLongerThanShiftIsRejected() throws {
        #expect(throws: DomainValidationError.self) {
            try ShiftTiming(
                startedAt: Date(timeIntervalSince1970: 0), endedAt: Date(timeIntervalSince1970: 3600),
                unpaidBreakSeconds: 3601)
        }
    }
}
