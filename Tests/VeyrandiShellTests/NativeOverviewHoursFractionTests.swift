import Testing
import VeyrandiCore

@testable import VeyrandiUI

struct NativeOverviewHoursFractionTests {
    private func share(_ numerator: String, over denominator: String) throws -> ExactRational {
        try ExactRational(numerator: ExactDecimal(numerator), denominator: ExactDecimal(denominator))
    }

    @Test func twoFifthsOfThePayFillFortyPercent() throws {
        let fraction = NativeOverviewHoursFraction.value(of: try share("1200", over: "3000"))
        #expect(abs((fraction ?? -1) - 0.4) < 1e-9)
    }

    @Test func aShareIsRoundedToSixDecimals() throws {
        let fraction = NativeOverviewHoursFraction.value(of: try share("1", over: "3"))
        #expect(abs((fraction ?? -1) - 0.333333) < 1e-9)
    }

    @Test func aPurchaseAboveThePayFillsTheTrack() throws {
        #expect(NativeOverviewHoursFraction.value(of: try share("3", over: "2")) == 1)
        #expect(NativeOverviewHoursFraction.value(of: try share("3000", over: "3000")) == 1)
    }

    @Test func aNegativeShareFillsNothing() throws {
        #expect(NativeOverviewHoursFraction.value(of: try share("-1", over: "2")) == 0)
    }

    @Test func aValidZeroIsNotAMissingShare() {
        #expect(NativeOverviewHoursFraction.value(of: .zero) == 0)
        #expect(NativeOverviewHoursFraction.value(of: nil) == nil)
    }
}
