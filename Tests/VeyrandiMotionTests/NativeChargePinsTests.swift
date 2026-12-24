import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

struct NativeChargePinsTests {
    private func course(skipped: Bool = false) throws -> NativeChargeCourse {
        let day = { try FinancialDate(year: 2026, month: 10, day: $0) }
        return try .init(
            past: [
                .init(date: day(1), amount: Money("5", currency: .eur), kind: .past),
                .init(date: day(11), amount: Money("10", currency: .eur), kind: skipped ? .skipped : .past),
            ],
            planned: [.init(date: day(21), amount: Money("10", currency: .eur), kind: .planned)], today: day(16))
    }

    @Test func pinsStandAtTheirDatesAndHeightsFollowTheAmounts() throws {
        let pins = try NativeChargePins(course(), hidden: false)
        #expect(pins.pins.map(\.id) == [-2, -1, 0])
        #expect(pins.pins.map(\.place) == [0, 0.5, 1])
        #expect(pins.pins.map(\.height) == [0.5, 1, 1])
        #expect(pins.today == 0.75)
        #expect(pins.last == 0.5)
    }

    @Test func hiddenAmountsGiveEqualHeights() throws {
        let pins = try NativeChargePins(course(), hidden: true)
        #expect(Set(pins.pins.map(\.height)).count == 1)
    }

    @Test func aZeroPriceHasNoPinAndASmallPriceStaysSmall() throws {
        let day = { try FinancialDate(year: 2026, month: 10, day: $0) }
        let pins = { (amounts: [String]) in
            try NativeChargePins(
                .init(
                    past: [],
                    planned: amounts.enumerated().map {
                        try .init(
                            date: day(17 + $0.offset), amount: Money($0.element, currency: .eur), kind: .planned)
                    }, today: day(16)), hidden: false
            ).pins.map(\.height)
        }
        #expect(try pins(["0", "1", "10"]) == [0, 0.1, 1])
        #expect(try pins(["0", "0"]) == [0, 0])
    }

    @Test func twoCurrenciesGiveEqualHeights() throws {
        let day = { try FinancialDate(year: 2026, month: 10, day: $0) }
        let pins = try NativeChargePins(
            .init(
                past: [.init(date: day(1), amount: Money("10", currency: .usd), kind: .past)],
                planned: [.init(date: day(21), amount: Money("1500", currency: Currency(code: "JPY")), kind: .planned)],
                today: day(16)),
            hidden: false)
        #expect(Set(pins.pins.map(\.height)).count == 1)
    }

    @Test func anUnknownPriceIsMarked() throws {
        let day = { try FinancialDate(year: 2026, month: 10, day: $0) }
        let course = try NativeChargeCourse(
            past: [.init(date: day(1), amount: Money("10", currency: .eur), kind: .past)],
            planned: [.init(date: day(21), amount: nil, kind: .planned)], today: day(16))
        #expect(NativeChargePins(course, hidden: false).pins.map(\.isKnown) == [true, false])
        #expect(NativeChargePins(course, hidden: true).pins.map(\.isKnown) == [true, true])
    }

    @Test func aSkippedChargeStaysLow() throws {
        let pins = try NativeChargePins(course(skipped: true), hidden: false)
        #expect(pins.pins[1].height < 0.2)
    }

    @Test func aSingleChargeOfTodayStandsInTheMiddle() throws {
        let today = try FinancialDate(year: 2026, month: 10, day: 16)
        let pins = NativeChargePins(
            .init(past: [], planned: [.init(date: today, amount: nil, kind: .planned)], today: today), hidden: false)
        #expect(pins.pins.map(\.place) == [0.5])
        #expect(pins.last == nil)
    }
}
