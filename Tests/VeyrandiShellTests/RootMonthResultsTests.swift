#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiUI

    /// The result captions of the root month row, on the example book: records in September 2026 in EUR and GEL.
    @Suite("Root month results")
    struct RootMonthResultsTests {
        private func input(rates: Bool) async throws -> (RootMonthResults.Input, NativeStoryMonth, NativeStoryMonth) {
            let (read, dataset) = try await SeededOverview.seeded()
            let september = try NativeStoryMonth(year: 2026, month: 9)
            let august = try NativeStoryMonth(year: 2026, month: 8)
            let input = try RootMonthResults.Input(
                read: read, reportingCurrency: dataset.reportingCurrency,
                rates: rates ? dataset.manualRates().map(\.basis) : [], today: dataset.referenceDate,
                months: [september, august], locale: Locale(identifier: "en_US"))
            return (input, september, august)
        }

        @Test("A month shows the difference that Overview shows for it, with the estimate mark")
        func monthWithRecords() async throws {
            let (input, september, _) = try await input(rates: true)
            // Overview shows this figure for September of the example book.
            #expect(input.captions()[september] == "\u{2248}\u{00A0}+€1,979.03")
        }

        @Test("A month with no income or expense record has no result")
        func emptyMonth() async throws {
            let (input, _, august) = try await input(rates: true)
            #expect(input.captions()[august] == nil)
        }

        @Test("A month with an amount that has no rate to the reporting currency has no result")
        func missingRate() async throws {
            let (input, september, _) = try await input(rates: false)
            #expect(input.captions()[september] == nil)
        }
    }
#endif
