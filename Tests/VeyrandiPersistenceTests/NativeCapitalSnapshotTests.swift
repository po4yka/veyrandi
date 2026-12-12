import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeCapitalSnapshotTests {
    private func book(_ fixture: NativeLedgerFixture) throws -> LedgerBook {
        try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private func capital(
        _ fixture: NativeLedgerFixture, _ book: LedgerBook, today: FinancialDate
    ) throws -> NativeOverviewCapital {
        try NativeOverviewProjection.calculate(
            read: fixture.read(book), query: query(fixture, today: today)
        ).capital
    }

    private func query(_ fixture: NativeLedgerFixture, today: FinancialDate) throws -> NativeOverviewQuery {
        let month = try FinancialDateRange(
            start: .init(year: today.year, month: today.month, day: 1), end: today)
        return try .init(
            period: month, today: today, firstWeekday: 2, reportingCurrency: .eur, rates: [],
            valuationInstant: fixture.instant, timeZone: .gmt)
    }

    @Test func savedAndMonthEndEstimatesSurviveArchiveAndRestore() throws {
        let fixture = try NativeLedgerFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let day = try FinancialDate(year: 2026, month: 8, day: 31)
        let usd = try AccountUnit(
            metadata: metadata, account: .init(spaceID: fixture.space, id: fixture.destination.id), currency: .usd)
        let cash = try AccountOpening(
            metadata: metadata, unit: fixture.sourceUnit, amount: Money("500", currency: .eur), date: day)
        let debt = try AccountOpening(metadata: metadata, unit: usd, amount: Money("-100", currency: .usd), date: day)
        let setup = try fixture.command(
            "setup",
            [
                .account(fixture.source), .account(fixture.destination), .unit(fixture.sourceUnit), .unit(usd),
                .opening(cash), .opening(debt),
            ])
        let start = try LedgerBook(spaceID: fixture.space).applying(setup, at: fixture.instant).book
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.92"),
            provenance: .init(source: "Manual", date: day, observedAt: fixture.instant, manualOverride: true))
        let query = try NativeOverviewQuery(
            period: .init(start: day.adding(days: 1), end: fixture.day), today: fixture.day, reportingCurrency: .eur,
            rates: [rate], valuationInstant: fixture.instant, timeZone: .gmt)
        let prepared = try #require(
            try NativeCapitalSnapshotPreparation.monthEnds(
                query: query, read: fixture.read(start), deviceID: fixture.device, at: fixture.instant))
        let monthEnd = try start.applying(prepared.command, at: fixture.instant).book
        let read = try fixture.read(monthEnd)
        let current = try NativeOverviewProjection.calculate(read: read, query: query).capital
        let manual = try NativeCapitalSnapshotPreparation.save(
            capital: current, today: fixture.day, currency: .eur, read: read, deviceID: fixture.device,
            operationID: UUID(), at: fixture.instant)
        let saved = try monthEnd.applying(manual.command, at: fixture.instant).book
        let decoded = try LedgerArchive.decode(LedgerArchive.encode(saved), spaceID: fixture.space)
        let restored = try LedgerRestore.rebuild(decoded, destination: SpaceID()).book
        let expected = CapitalSnapshot.Estimates(assets: false, liabilities: true, netWorth: true)
        #expect(restored.capital.snapshots.map(\.estimates) == [expected, expected])
        #expect(
            restored.capital.snapshots.map(\.netWorth)
                == (try [Money("408", currency: .eur), Money("408", currency: .eur)]))
    }

    @Test func aSavedSnapshotKeepsItsFiguresAfterLaterRecords() throws {
        let fixture = try NativeLedgerFixture()
        let start = try book(fixture)
        let now = try capital(fixture, start, today: fixture.day)
        let prepared = try NativeCapitalSnapshotPreparation.save(
            capital: now, today: fixture.day, currency: .eur, read: fixture.read(start), deviceID: fixture.device,
            operationID: UUID(), at: fixture.instant.addingTimeInterval(60))
        let saved = try start.applying(prepared.command, at: fixture.instant.addingTimeInterval(60)).book
        let snapshot = try #require(saved.capital.snapshots.first)
        #expect(snapshot.origin == .saved && snapshot.date == fixture.day)
        #expect(snapshot.netWorth == now.netWorth && snapshot.assets == now.assetTotal)
        #expect(try saved.balances(asOf: fixture.day) == start.balances(asOf: fixture.day))
        #expect(try LedgerArchive.decode(LedgerArchive.encode(saved), spaceID: fixture.space) == saved)
        let restored = try LedgerRestore.rebuild(saved, destination: SpaceID()).book
        #expect(restored.capital.snapshots.first?.netWorth == snapshot.netWorth)

        #expect(try saved.applying(prepared.command, at: fixture.instant.addingTimeInterval(120)).book == saved)
        #expect(throws: DomainValidationError.self) {
            try saved.applying(
                fixture.command("again", [.capitalSnapshot(snapshot)]), at: fixture.instant.addingTimeInterval(120))
        }
        #expect(!NativeCapitalSnapshotPreparation.isStale(snapshot, current: now.netWorth))
        #expect(!NativeCapitalSnapshotPreparation.isStale(snapshot, current: nil))
        let other = try Money("1", currency: .eur)
        #expect(NativeCapitalSnapshotPreparation.isStale(snapshot, current: other))
    }

    @Test("An imported capital value keeps its origin in the archive and does not replace a saved value")
    func importedValue() throws {
        let fixture = try NativeLedgerFixture()
        let start = try book(fixture)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        func imported(_ date: FinancialDate) throws -> CapitalSnapshot {
            try .init(
                metadata: metadata, date: date, origin: .imported, currency: .eur, assets: nil, liabilities: nil,
                netWorth: Money("12400.00", currency: .eur), estimates: .exact)
        }
        let earlier = try imported(FinancialDate(year: 2024, month: 12, day: 31))
        let history = try start.applying(
            fixture.command("history", [.capitalSnapshot(earlier)]), at: fixture.instant
        ).book
        let stored = try #require(history.capital.snapshots.first)
        #expect(stored.origin == .imported && stored.netWorth == earlier.netWorth)
        #expect(stored.estimates == .exact)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(history), spaceID: fixture.space) == history)
        let restored = try LedgerRestore.rebuild(history, destination: SpaceID()).book
        #expect(restored.capital.snapshots.map(\.origin) == [.imported])

        let now = try capital(fixture, history, today: fixture.day)
        let prepared = try NativeCapitalSnapshotPreparation.save(
            capital: now, today: fixture.day, currency: .eur, read: fixture.read(history), deviceID: fixture.device,
            operationID: UUID(), at: fixture.instant.addingTimeInterval(60))
        let saved = try history.applying(prepared.command, at: fixture.instant.addingTimeInterval(60)).book
        for date in [fixture.day, earlier.date] {
            #expect(throws: DomainValidationError.duplicateIdentity) {
                try saved.applying(
                    fixture.command("import \(date)", [.capitalSnapshot(try imported(date))]),
                    at: fixture.instant.addingTimeInterval(120))
            }
        }
        #expect(saved.capital.snapshots.map(\.origin) == [.imported, .saved])
    }

    @Test func eachCompletedMonthEndGetsOneAutomaticSnapshot() throws {
        let fixture = try NativeLedgerFixture()
        let start = try book(fixture)
        let today = fixture.day
        let first = try #require(
            try NativeCapitalSnapshotPreparation.monthEnds(
                query: query(fixture, today: today),
                read: fixture.read(start), deviceID: fixture.device, at: fixture.instant.addingTimeInterval(60)))
        let once = try start.applying(first.command, at: fixture.instant.addingTimeInterval(60)).book
        #expect(once.capital.snapshots.map(\.origin) == [.monthEnd])
        let lastMonthEnd = try FinancialDate(year: today.year, month: today.month, day: 1).adding(days: -1)
        #expect(once.capital.snapshots.first?.date == lastMonthEnd)
        #expect(
            try NativeCapitalSnapshotPreparation.monthEnds(
                query: query(fixture, today: today),
                read: fixture.read(once), deviceID: fixture.device, at: fixture.instant.addingTimeInterval(120))
                == nil)

        let later = try today.adding(days: 62)
        let next = try #require(
            try NativeCapitalSnapshotPreparation.monthEnds(
                query: query(fixture, today: later),
                read: fixture.read(once), deviceID: fixture.device, at: fixture.instant.addingTimeInterval(180)))
        let twice = try once.applying(next.command, at: fixture.instant.addingTimeInterval(180)).book
        let dates = twice.capital.snapshots.filter { $0.origin == .monthEnd }.map(\.date)
        #expect(dates.count == 3 && Set(dates).count == 3 && dates.first == lastMonthEnd)
        #expect(dates.allSatisfy { $0 < later })
    }

    @Test("Automatic snapshots fill every missing month when the chart covers fewer months")
    func fillsOlderMonths() throws {
        let fixture = try NativeLedgerFixture()
        let book = try book(fixture)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let dates = try [
            FinancialDate(year: 2025, month: 12, day: 31),
            FinancialDate(year: 2026, month: 10, day: 31),
        ]
        let operations = try dates.map { date in
            try LedgerCommandOperation.capitalSnapshot(
                .init(
                    metadata: metadata, date: date, origin: .monthEnd, currency: .eur,
                    assets: nil, liabilities: nil, netWorth: nil, estimates: .exact))
        }
        let stored = try book.applying(
            fixture.command("existing snapshots", operations), at: fixture.instant
        ).book
        let today = try FinancialDate(year: 2026, month: 11, day: 4)
        let prepared = try #require(
            try NativeCapitalSnapshotPreparation.monthEnds(
                query: query(fixture, today: today), read: fixture.read(stored), deviceID: fixture.device,
                at: fixture.instant))
        #expect(prepared.snapshots.map { $0.date.month } == Array(1...9))
        #expect(prepared.snapshots[1].date.day == 28)
        let saved = try stored.applying(prepared.command, at: fixture.instant).book
        #expect(saved.capital.snapshots.count == 11)
    }

    @Test func capitalCommandsKeepTheSnapshotsOfTheBook() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let now = try capital(fixture, read.ledger, today: fixture.day)
        let prepared = try NativeCapitalSnapshotPreparation.save(
            capital: now, today: fixture.day, currency: .eur, read: read, deviceID: fixture.device,
            operationID: UUID(), at: fixture.instant)
        let saved = try read.ledger.applying(prepared.command, at: fixture.instant).book
        let review = try InvestmentTradeFixture.review(
            fixture, read: fixture.read(saved), side: .buy, quantity: "1", gross: "10", fee: "1")
        let traded = try saved.applying(
            fixture.command(
                "trade", [.reviewedInvestmentTrade(review)],
                identity: .init(
                    payloadDigest: "trade",
                    expectedRevisions: [
                        .init(
                            target: .assetPosition(
                                .init(spaceID: fixture.space, id: saved.capital.holdings[0].position.id)),
                            revision: review.source.position.metadata.revision)
                    ]), detailed: true),
            at: fixture.instant
        ).book
        #expect(traded.capital.snapshots == saved.capital.snapshots)
        let split = try InvestmentActionFixture.prepare(
            fixture, read: fixture.read(saved), kind: .split(numerator: .init("2"), denominator: .init("1")))
        #expect(try saved.applying(split.command, at: fixture.instant).book.capital.snapshots.count == 1)
    }
}
