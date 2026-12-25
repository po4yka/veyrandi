import Foundation
#if os(iOS)
    import Combine
    import Foundation
    import SwiftUI
    import Testing
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiUI

    @Suite("Root month results")
    struct RootMonthResultsTests {
        private func input(rates: Bool) async throws -> (RootMonthResults.Input, NativeStoryMonth) {
            let (read, dataset) = try await SeededOverview.seeded()
            let september = try NativeStoryMonth(year: 2026, month: 9)
            let input = try RootMonthResults.Input(
                read: read, reportingCurrency: dataset.reportingCurrency,
                rates: rates ? dataset.manualRates().map(\.basis) : [], today: dataset.referenceDate,
                months: [september], locale: Locale(identifier: "en_US"))
            return (input, september)
        }

        @Test("The month of today shows the difference that Overview shows for it, and states that it is in progress")
        func monthWithRecords() async throws {
            let (input, september) = try await input(rates: true)
            #expect(input.captions()[september] == "\u{2248}\u{00A0}+€1,979.03 · in progress")
        }

        @Test("Only the month of today states that it is in progress, in the language of the row")
        func monthInProgress() throws {
            let book = try MonthBook()
            let events = try [
                book.event(.income, "100", month: 9), book.event(.expense, "40", month: 9),
                book.event(.income, "100", month: 8), book.event(.expense, "40", month: 8),
            ]
            let english = try book.input(events: events).captions()
            #expect(try english[book.month(9)] == "+€60.00 · in progress")
            #expect(try english[book.month(8)] == "+€60.00")
            let russian = try book.input(events: events, locale: Locale(identifier: "ru_RU")).captions()
            #expect(try russian[book.month(9)] == "+60,00\u{00A0}€ · период не завершён")
        }

        @Test("A change of the unit keeps the last results until the new ones are ready, and hidden amounts show none")
        func resultsDuringAChangeOfTheUnit() throws {
            let book = try MonthBook()
            var input = try book.input(events: [book.event(.income, "100", month: 7)])
            let read = RootMonthResults.Read(input: input, captions: input.captions())
            let settled = try #require(read.shown(for: input))
            #expect(!settled.waiting)
            input.figures = FigureRenderer(selected: true, lifeTime: nil, hidden: false, locale: input.locale)
            let changed = try #require(read.shown(for: input))
            #expect(changed.waiting)
            #expect(try changed.captions[book.month(7)] == "+€100.00")
            #expect(read.shown(for: nil) == nil)
        }

        @Test("The root header keeps the month row when the unit switch appears and goes away")
        @MainActor func rowDuringAChangeOfTheHeader() {
            let shell = makeShellState()
            let log = RowLog()
            let host = UIHostingController(
                rootView: NativeRootHeader(placement: .scroll, period: AnyView(LoggedRow(log: log))).environment(shell))
            host.view.frame = CGRect(x: 0, y: 0, width: 390, height: 600)
            for unit in [false, true, false] {
                shell.lifeTimeUnit = unit
                host.view.setNeedsLayout()
                host.view.layoutIfNeeded()
            }
            #expect(log.units == [false, true])
            #expect(log.rows == 1)
        }

        @Test("A month with no income or expense record has no result")
        func emptyMonth() throws {
            let book = try MonthBook()
            let captions = try book.input(events: [
                book.event(.income, "100", month: 7), book.event(.expense, "40", month: 9),
            ]).captions()
            #expect(try captions[book.month(7)] == "+€100.00")
            #expect(try captions[book.month(8)] == nil)
        }

        @Test("A month with an amount that has no rate to the reporting currency has no result")
        func missingRate() async throws {
            let (input, september) = try await input(rates: false)
            #expect(input.captions()[september] == nil)
        }

        @Test("A converted amount gives the estimate mark also when its rate has the date of the cutoff")
        func rateOnTheCutoffDay() throws {
            let book = try MonthBook()
            let input = try book.input(
                events: [book.event(.income, "100", month: 7), book.event(.expense, "100", month: 7, lari: true)],
                rates: [
                    .manual(pair: .init(source: .gel, destination: .eur), rate: "0.5", date: book.today)
                ])
            #expect(try input.captions()[book.month(7)] == "\u{2248}\u{00A0}+€50.00")
        }

        @Test("A deficit month starts with the minus sign U+2212 and has no estimate mark in one currency")
        func deficitMonth() throws {
            let book = try MonthBook()
            let input = try book.input(events: [
                book.event(.income, "100", month: 6), book.event(.expense, "250.50", month: 6),
            ])
            #expect(try input.captions()[book.month(6)] == "\u{2212}€150.50")
        }

        @Test("A result of zero has no sign")
        func zeroResult() throws {
            let book = try MonthBook()
            let input = try book.input(events: [
                book.event(.income, "80", month: 5), book.event(.expense, "80", month: 5),
            ])
            #expect(try input.captions()[book.month(5)] == "€0.00")
        }

        @Test("A Russian result has the decimal comma and the currency after the number")
        func russianFormat() throws {
            let book = try MonthBook()
            let input = try book.input(
                events: [
                    book.event(.income, "100", month: 6), book.event(.expense, "250.50", month: 6),
                    book.event(.income, "100", month: 7), book.event(.expense, "100", month: 7, lari: true),
                ],
                rates: [
                    .manual(pair: .init(source: .gel, destination: .eur), rate: "0.5", date: book.today)
                ], locale: Locale(identifier: "ru_RU"))
            let captions = input.captions()
            #expect(try captions[book.month(6)] == "\u{2212}150,50\u{00A0}€")
            #expect(try captions[book.month(7)] == "\u{2248}\u{00A0}+50,00\u{00A0}€")
        }

        @Test("A month with only a transfer or only an opening has no result")
        func noIncomeOrExpense() throws {
            let book = try MonthBook()
            let input = try book.input(
                events: [book.transfer("100", month: 4)],
                openings: [
                    AccountOpening(
                        metadata: book.metadata, unit: book.euro, amount: Money("900", currency: .eur),
                        date: FinancialDate(year: 2026, month: 3, day: 2))
                ])
            let captions = input.captions()
            #expect(try captions[book.month(4)] == nil)
            #expect(try captions[book.month(3)] == nil)
        }

        @Test("A long history keeps equal month numbers in different years separate")
        func sparseHistory() throws {
            let book = try MonthBook()
            let input = try book.input(events: [book.event(.expense, "12", month: 7)])
            var month = NativeStoryMonth(containing: input.today)
            var months = [month]
            for _ in 1..<120 {
                month = try month.previous()
                months.append(month)
            }
            let history = RootMonthResults.Input(
                read: input.read, reportingCurrency: input.reportingCurrency, rates: input.rates,
                today: input.today, months: months, locale: input.locale)
            #expect(try history.captions() == [book.month(7): "\u{2212}€12.00"])
        }

        @Test("A month after today has no result, also with a record in it")
        func futureMonth() throws {
            let book = try MonthBook()
            let input = try book.input(events: [
                book.event(.income, "100", month: 10), book.event(.expense, "500", month: 10),
            ])
            #expect(try input.captions()[book.month(10)] == nil)
        }
    }

    private struct MonthBook {
        let space = SpaceID()
        let metadata: RecordMetadata
        let account: Account
        let savings: Account
        let euro: AccountUnit
        let lari: AccountUnit
        let savingsEuro: AccountUnit
        let today: FinancialDate
        private let instant = Date(timeIntervalSince1970: 1_790_208_000)

        init() throws {
            metadata = try RecordMetadata(spaceID: space, createdAt: instant)
            account = try Account(metadata: metadata, name: "Checking", type: .bank)
            savings = try Account(metadata: metadata, name: "Savings", type: .bank)
            euro = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
            lari = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .gel)
            savingsEuro = try AccountUnit(
                metadata: metadata, account: .init(spaceID: space, id: savings.id), currency: .eur)
            today = try FinancialDate(year: 2026, month: 9, day: 24)
        }

        func month(_ month: Int) throws -> NativeStoryMonth { try .init(year: 2026, month: month) }

        func event(
            _ purpose: ComponentPurpose, _ amount: String, month: Int, lari: Bool = false
        ) throws -> LedgerEvent {
            let unit = lari ? self.lari : euro
            let money = try Money(amount, currency: unit.currency)
            let component = try EventComponent(metadata: metadata, purpose: purpose, amount: money)
            let movement = try AccountMovement(
                metadata: metadata, component: .init(spaceID: space, id: component.id), unit: unit,
                amount: purpose == .income ? money : money.negated())
            return try LedgerEvent(
                metadata: metadata,
                dates: .init(financialDate: FinancialDate(year: 2026, month: month, day: 5), recordedAt: instant),
                content: .init(components: [component], movements: [movement]))
        }

        func transfer(_ amount: String, month: Int) throws -> LedgerEvent {
            let money = try Money(amount, currency: .eur)
            let component = try EventComponent(metadata: metadata, purpose: .transferPrincipal, amount: money)
            let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
            return try LedgerEvent(
                metadata: metadata,
                dates: .init(financialDate: FinancialDate(year: 2026, month: month, day: 5), recordedAt: instant),
                content: .init(
                    components: [component],
                    movements: [
                        AccountMovement(metadata: metadata, component: reference, unit: euro, amount: money.negated()),
                        AccountMovement(metadata: metadata, component: reference, unit: savingsEuro, amount: money),
                    ]))
        }

        func input(
            events: [LedgerEvent], openings: [AccountOpening] = [], rates: [ExchangeRateBasis] = [],
            locale: Locale = Locale(identifier: "en_US")
        ) throws -> RootMonthResults.Input {
            let owner = EntityID<LocalIdentity>()
            let ledger = try LedgerBook(
                spaceID: space, accounts: [account, savings], units: [euro, lari, savingsEuro], openings: openings,
                events: events)
            let read = try FinancialEngineRead(
                ledger: ledger,
                basis: .init(
                    spaceID: space, principal: owner, storeID: UUID(), storeGeneration: .initial,
                    accessRevision: .init(spaceID: space, generation: .initial)))
            return try .init(
                read: read, reportingCurrency: .eur, rates: rates, today: today,
                months: (3...10).map { try month($0) }, locale: locale)
        }
    }

    @MainActor private final class RowLog {
        var rows = 0
        var units: Set<Bool> = []
    }

    @MainActor private final class LoggedRowState: ObservableObject {
        init(log: RowLog) { log.rows += 1 }
    }

    private struct LoggedRow: View {
        let log: RowLog
        @Environment(ShellState.self) private var shell
        @StateObject private var state: LoggedRowState

        init(log: RowLog) {
            self.log = log
            _state = StateObject(wrappedValue: LoggedRowState(log: log))
        }

        var body: some View {
            log.units.insert(shell.lifeTimeUnit)
            return Text(verbatim: "September")
        }
    }
#endif
