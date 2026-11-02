import Testing

@testable import VeyrandiUI

/// The widths of the capital balance bar. The expected widths are calculated by hand: on a bar of 300 with a gap of
/// 2 the two segments share 298, so the shares 0.85 and 0.15 give 253.3 and 44.7.
struct NativeBalanceBarGeometryTests {
    @Test func twoSegmentsShareTheWidthLessTheGap() {
        let widths = NativeBalanceBarGeometry.widths(
            netWeight: 0.85, liabilitiesWeight: 0.15, width: 300, gap: 2, cap: 6)
        #expect(abs(widths.net - 253.3) < 1e-9)
        #expect(abs(widths.liabilities - 44.7) < 1e-9)
        #expect(abs(widths.net + widths.liabilities + 2 - 300) < 1e-9)
    }

    @Test func aSegmentShorterThanItsCapStaysHiddenAndTheOtherTakesTheBar() {
        // 0.005 of 298 is 1.49, which is shorter than the cap of 6.
        let small = NativeBalanceBarGeometry.widths(
            netWeight: 0.995, liabilitiesWeight: 0.005, width: 300, gap: 2, cap: 6)
        #expect(small.liabilities == 0)
        #expect(abs(small.net - 300) < 1e-9)
        let smallNet = NativeBalanceBarGeometry.widths(
            netWeight: 0.004, liabilitiesWeight: 0.996, width: 300, gap: 2, cap: 6)
        #expect(smallNet.net == 0)
        #expect(abs(smallNet.liabilities - 300) < 1e-9)
    }

    @Test func aNegativeNetWorthDrawsTheLiabilitiesOnlyAndNoLiabilityDrawsTheNetWorthOnly() {
        let negative = NativeBalanceBarGeometry.widths(
            netWeight: 0, liabilitiesWeight: 1, width: 300, gap: 2, cap: 6)
        #expect(negative.net == 0)
        #expect(negative.liabilities == 300)
        let free = NativeBalanceBarGeometry.widths(netWeight: 1, liabilitiesWeight: 0, width: 300, gap: 2, cap: 6)
        #expect(free.net == 300)
        #expect(free.liabilities == 0)
    }

    @Test func nothingDrawsWithoutWidthOrWeight() {
        let none = NativeBalanceBarGeometry.widths(netWeight: 0, liabilitiesWeight: 0, width: 300, gap: 2, cap: 6)
        #expect(none.net == 0 && none.liabilities == 0)
        let narrow = NativeBalanceBarGeometry.widths(netWeight: 0.5, liabilitiesWeight: 0.5, width: 0, gap: 2, cap: 6)
        #expect(narrow.net == 0 && narrow.liabilities == 0)
        let nan = NativeBalanceBarGeometry.widths(
            netWeight: .nan, liabilitiesWeight: 0.5, width: 300, gap: 2, cap: 6)
        #expect(nan.net == 0)
        #expect(nan.liabilities == 300)
    }
}
