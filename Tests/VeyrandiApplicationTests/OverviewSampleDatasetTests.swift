import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeOverviewSampleDatasetTests {
    @Test func seedRejectsNonPristineOrWrongOwnerBook() async throws {
        let scope = NativeOverviewScope(ownerID: .init(), spaceID: .init())
        let metadata = try RecordMetadata(spaceID: scope.spaceID, createdAt: Date(timeIntervalSince1970: 1))
        let account = try Account(metadata: metadata, name: "Personal bank", type: .bank)
        let personal = try LedgerBook(spaceID: scope.spaceID, accounts: [account])
        let repository = try OverviewSampleRepository(scope: scope, book: personal)
        let store = OverviewSampleStore()
        let sample = try NativeOverviewSampleDataset(scope: scope, deviceID: UUID())
        await #expect(throws: DomainValidationError.conflict) {
            try await sample.seed(repository: repository, overviewStore: store)
        }
        #expect(try await repository.read(spaceID: scope.spaceID).ledger == personal)
        let wrong = try NativeOverviewSampleDataset(
            scope: .init(ownerID: .init(), spaceID: scope.spaceID), deviceID: UUID())
        await #expect(throws: DomainValidationError.scopeMismatch) {
            try await wrong.seed(repository: repository, overviewStore: store)
        }
    }

    @Test func priorAcceptedContentIsPreservedDuringSeedRecovery() async throws {
        let scope = NativeOverviewScope(ownerID: .init(), spaceID: .init())
        let repository = try OverviewSampleRepository(scope: scope)
        let store = OverviewSampleStore()
        let custom = try NativeOverviewState(scope: scope, blocks: [])
        let accepted = try await store.save(custom, expectedRevision: .initial)
        let sample = try NativeOverviewSampleDataset(scope: scope, deviceID: UUID())
        let seeded = try await sample.seed(repository: repository, overviewStore: store)
        #expect(seeded.state == accepted)
        #expect(!seeded.read.ledger.events.isEmpty)
    }

    @Test func exampleBookUsesAcceptedSourcesAndSeedDoesNotOverwriteLaterChanges() async throws {
        let scope = NativeOverviewScope(ownerID: .init(), spaceID: .init())
        let sample = try NativeOverviewSampleDataset(scope: scope, deviceID: UUID())
        let repository = try OverviewSampleRepository(scope: scope)
        let store = OverviewSampleStore()
        let seeded = try await sample.seed(repository: repository, overviewStore: store)
        let month = try FinancialDateRange(
            start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 30))
        let query = try NativeOverviewQuery(
            period: month, today: sample.referenceDate, reportingCurrency: .eur,
            rates: sample.manualRates().map(\.basis), valuationInstant: sample.referenceInstant, timeZone: .gmt)
        let snapshot = try NativeOverviewProjection.calculate(read: seeded.read, query: query)
        #expect(snapshot.report.value?.totals.income.value == ExactRational(try ExactDecimal("3410")))
        #expect(snapshot.report.value?.totals.netSpending.value == ExactRational(try ExactDecimal("1430.9685")))
        #expect(snapshot.report.value?.totals.savings.value == ExactRational(try ExactDecimal("1979.0315")))
        #expect(snapshot.capital.assetTotal == (try Money("13801.5", currency: .eur)))
        #expect(snapshot.capital.liabilityTotal == (try Money("1920", currency: .eur)))
        #expect(snapshot.capital.monthChange == (try Money("2023.03", currency: .eur)))
        #expect(snapshot.capital.valuationChange == (try Money("44", currency: .eur)))
        #expect(snapshot.firstGoal?.compactPercent == (try ExactDecimal("60")))
        #expect(snapshot.upcoming.count == 7)
        #expect(
            try snapshot.upcoming.compactMap(\.amount).reduce(Money(.zero, currency: .eur)) {
                try $0.adding($1)
            } == Money("863.89", currency: .eur))
        let budget = try #require(seeded.read.ledger.planning.budgets.first)
        #expect(seeded.read.ledger.planning.budgets.count == 1)
        #expect(budget.schedule.limit == (try Money("400", currency: .eur)))
        #expect(budget.rules.compactMap(\.limit) == (try ["250", "120", "30"].map { try Money($0, currency: .eur) }))
        #expect(
            seeded.read.ledger.planning.repeatingPayments.map(\.rule.name).sorted() == [
                "Gym", "Rent", "Weekly groceries",
            ])
        let history = seeded.read.ledger.capital.snapshots
        #expect(history.count == 6)
        #expect(history.map(\.date).max() == (try FinancialDate(year: 2026, month: 8, day: 31)))
        #expect(history.allSatisfy { $0.origin == .monthEnd })
        let august = try #require(history.first { $0.date == (try? FinancialDate(year: 2026, month: 8, day: 31)) })
        #expect(august.assets == (try Money("11778.47", currency: .eur)))
        let lari = try #require(seeded.read.ledger.units.first { $0.currency == Currency.gel })
        #expect(lari.currency == Currency.gel)
        let rate = try #require(try sample.manualRates().first?.basis)
        #expect(rate.pair == CurrencyPair(source: Currency.gel, destination: Currency.eur))
        #expect(rate.rate == (try ExactDecimal("0.35")))
        #expect(snapshot.reportUsesConversion)
        #expect(!snapshot.incomeUsesConversion)
        #expect(snapshot.expenseUsesConversion)
        let converted = try #require(
            snapshot.days.first { $0.date == (try? FinancialDate(year: 2026, month: 9, day: 22)) })
        #expect(converted.expenseEstimated)
        #expect(!converted.incomeEstimated)
        let calendar = try NativeCalendarCalculation.make(
            report: #require(snapshot.report.value), month: NativeStoryMonth(year: 2026, month: 9),
            today: sample.referenceDate, firstWeekday: 2)
        #expect(calendar.estimated)
        #expect(calendar.days[21].estimated)
        #expect(!calendar.days[23].estimated)
        let trip = try #require(seeded.state.trips.first)
        let tripResult = try NativeOverviewTripProjection.calculate(
            trip: trip, read: seeded.read, today: sample.referenceDate)
        #expect(tripResult.spent?.money == (try Money("48.03", currency: .eur)))
        let work = try #require(seeded.state.workInsight)
        let resolved = try NativeWorkComparison.resolve(
            work, jobs: [], plans: [], book: seeded.read.ledger, read: seeded.read
        ).get()
        #expect(
            try resolved.calculate(read: seeded.read, cutoff: sample.referenceDate)?.workHours
                == ExactRational(try ExactDecimal("80")))
        let edited = try seeded.state.replacing(blocks: [])
        let accepted = try await store.save(edited, expectedRevision: seeded.state.revision)
        let later = try Account(
            metadata: .init(spaceID: scope.spaceID, createdAt: sample.referenceInstant),
            name: "My new cash account", type: .cash)
        let change = try LedgerCommand(
            identity: .init(operationID: UUID(), payloadDigest: "user-account-after-example"),
            operations: [.account(later)], authorDeviceID: sample.deviceID)
        let editedRead = try await repository.commit(
            change, expectedBasis: seeded.read.basis, at: sample.referenceInstant
        ).read
        let repeated = try await sample.seed(repository: repository, overviewStore: store)
        #expect(repeated.read == editedRead)
        #expect(repeated.state == accepted)
    }

    @Test(
        "Each complete earlier month has income, usual expenses, and a month end that agrees with its records",
        arguments: [
            (
                7, 31, "2025", "175", "11555.25",
                ["754.3", "314.4", "244.5", "103", "239.46", "317.5", "51.84"]
            ),
            (
                8, 31, "1989.78", "210.22", "11778.47",
                ["748.2", "297.6", "209.2", "77.5", "580.94", "24.5", "51.84"]
            ),
        ])
    func earlierMonthsAreComplete(
        month: Int, lastDay: Int, spending: String, savings: String, assets: String, categories: [String]
    ) async throws {
        let scope = NativeOverviewScope(ownerID: .init(), spaceID: .init())
        let sample = try NativeOverviewSampleDataset(scope: scope, deviceID: UUID())
        let seeded = try await sample.seed(
            repository: OverviewSampleRepository(scope: scope), overviewStore: OverviewSampleStore())
        let end = try FinancialDate(year: 2026, month: month, day: lastDay)
        let query = try NativeOverviewQuery(
            period: .init(start: .init(year: 2026, month: month, day: 1), end: end), today: sample.referenceDate,
            reportingCurrency: .eur, rates: sample.manualRates().map(\.basis),
            valuationInstant: sample.referenceInstant, timeZone: .gmt)
        let snapshot = try NativeOverviewProjection.calculate(read: seeded.read, query: query)
        let report = try #require(snapshot.report.value)
        #expect(report.totals.income.value == ExactRational(try ExactDecimal("2200")))
        #expect(report.totals.netSpending.value == ExactRational(try ExactDecimal(spending)))
        #expect(report.totals.savings.value == ExactRational(try ExactDecimal(savings)))
        let names = ["Housing", "Groceries", "Eating out", "Transport", "Travel", "Health", "Subscriptions"]
        let totals = try NativeOverviewProjection.categories(report: report, book: seeded.read.ledger)
        for (name, amount) in zip(names, categories) {
            let total = try #require(totals.first { $0.name == name })
            #expect(total.amount.value == ExactRational(try ExactDecimal(amount)), "\(name)")
        }
        let saved = try #require(seeded.read.ledger.capital.snapshots.first { $0.date == end })
        #expect(saved.assets == (try Money(assets, currency: .eur)))
    }
}

actor OverviewSampleRepository: LedgerRepository {
    private var value: FinancialEngineRead
    init(scope: NativeOverviewScope, book: LedgerBook? = nil) throws {
        let book = try book ?? LedgerBook(spaceID: scope.spaceID)
        value = try .init(
            ledger: book,
            basis: .init(
                spaceID: scope.spaceID, principal: scope.ownerID, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: scope.spaceID, generation: .initial)))
    }
    func read(spaceID: SpaceID) async throws -> FinancialEngineRead {
        guard value.ledger.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
        return value
    }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        guard expectedBasis == value.basis else { throw DomainValidationError.conflict }
        let application = try value.ledger.applying(command, at: instant)
        let old = value.basis
        value = try .init(
            ledger: application.book,
            basis: .init(
                spaceID: old.spaceID, principal: old.principal, storeID: old.storeID,
                storeGeneration: application.book.generation, accessRevision: old.accessRevision))
        return try .init(application: application, read: value)
    }
}

actor OverviewSampleStore: NativeOverviewStore {
    private var values: [NativeOverviewScope: NativeOverviewState] = [:]
    func read(scope: NativeOverviewScope) async throws -> NativeOverviewState {
        try values[scope] ?? .init(scope: scope)
    }
    func save(_ value: NativeOverviewState, expectedRevision: Revision) async throws -> NativeOverviewState {
        let current = try await read(scope: value.scope)
        guard current.revision == expectedRevision else { throw DomainValidationError.conflict }
        let accepted = try value.replacing(revision: expectedRevision.advanced())
        values[value.scope] = accepted
        return accepted
    }
}
