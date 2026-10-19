import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

/// The trend of the net worth history as the chart reads it: where a missing snapshot splits the line, and the
/// spoken text of a snapshot. The amounts are the synthetic March to August month ends and today of the history
/// tests: 6950.00, 7480.00, 7990.00, 8420.00, 8760.00, 8983.22, and 11059.00, with June missing in the first test.
struct NativeNetWorthHistoryTrendTests {
    private typealias Row = NativeNetWorthHistory.Row

    private func row(_ month: Int, _ day: Int, _ amount: String?, current: Bool = false) throws -> Row {
        Row(
            date: try FinancialDate(year: 2026, month: month, day: day),
            netWorth: try amount.map { try Money($0, currency: .eur) }, change: nil, isEstimated: false,
            isCurrent: current)
    }

    @Test func aMissingJuneSplitsTheLineIntoTwoRunsAndNothingCrossesIt() throws {
        let history = NativeNetWorthHistory(rows: [
            try row(3, 31, "6950.00"), try row(4, 30, "7480.00"), try row(5, 31, "7990.00"),
            try row(6, 30, nil), try row(7, 31, "8760.00"), try row(8, 31, "8983.22"),
            try row(9, 24, "11059.00", current: true),
        ])
        let runs = NativeChartGeometry.runs(history.rows) { $0.plotted != nil }
        #expect(runs.map(\.count) == [3, 3])
        #expect(runs[0].map(\.date) == (try dates([(3, 31), (4, 30), (5, 31)])))
        #expect(runs[1].map(\.date) == (try dates([(7, 31), (8, 31), (9, 24)])))
    }

    private func dates(_ days: [(Int, Int)]) throws -> [FinancialDate] {
        try days.map { try FinancialDate(year: 2026, month: $0.0, day: $0.1) }
    }

    @Test func aSnapshotIsSpokenAsTheExactAmountInWords() throws {
        let august = try Money("8983.22", currency: .eur)
        let today = try Money("11059.00", currency: .eur)
        #expect(NativeNetWorthHistorySpeech.amount(august, estimated: false, locale: englishLocale) == "8,983.22 euros")
        #expect(NativeNetWorthHistorySpeech.amount(today, estimated: false, locale: englishLocale) == "11,059.00 euros")
        #expect(
            NativeNetWorthHistorySpeech.amount(august, estimated: false, locale: russianLocale)
                == "8\u{A0}983,22 евро")
        #expect(
            NativeNetWorthHistorySpeech.amount(today, estimated: false, locale: russianLocale)
                == "11\u{A0}059,00 евро")
    }

    @Test func anEstimateIsSpokenWithAbout() throws {
        let august = try Money("8983.22", currency: .eur)
        #expect(
            NativeNetWorthHistorySpeech.amount(august, estimated: true, locale: englishLocale)
                == "About 8,983.22 euros")
        #expect(
            NativeNetWorthHistorySpeech.amount(august, estimated: true, locale: russianLocale)
                == "Примерно 8\u{A0}983,22 евро")
    }

    @Test func anIncompleteSnapshotIsSpokenAsUnavailable() {
        #expect(NativeNetWorthHistorySpeech.amount(nil, estimated: false, locale: englishLocale) == "Unavailable")
        #expect(NativeNetWorthHistorySpeech.amount(nil, estimated: true, locale: russianLocale) == "Недоступно")
    }
}
