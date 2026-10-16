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
            valuationInstant: sample.referenceInstant, timeZone: .gmt)
        let snapshot = try NativeOverviewProjection.calculate(read: seeded.read, query: query)
        #expect(snapshot.report.value?.totals.income.value == ExactRational(try ExactDecimal("3410")))
        #expect(snapshot.report.value?.totals.netSpending.value == ExactRational(try ExactDecimal("1378.22")))
        #expect(snapshot.report.value?.totals.savings.value == ExactRational(try ExactDecimal("2031.78")))
        #expect(snapshot.capital.assetTotal == (try Money("12979", currency: .eur)))
        #expect(snapshot.capital.liabilityTotal == (try Money("1920", currency: .eur)))
        #expect(snapshot.capital.monthChange == (try Money("2075.78", currency: .eur)))
        #expect(snapshot.capital.valuationChange == (try Money("44", currency: .eur)))
        #expect(snapshot.firstGoal?.compactPercent == (try ExactDecimal("60")))
        #expect(snapshot.upcoming.count == 3)
        #expect(
            try snapshot.upcoming.compactMap(\.amount).reduce(Money(.zero, currency: .eur)) {
                try $0.adding($1)
            } == Money("36.89", currency: .eur))
        let trip = try #require(seeded.state.trips.first)
        let tripResult = try NativeOverviewTripProjection.calculate(
            trip: trip, read: seeded.read, today: sample.referenceDate)
        #expect(tripResult.spent?.money == (try Money("48.03", currency: .eur)))
        let work = try #require(seeded.state.workInsight)
        #expect(
            try work.calculate(read: seeded.read, cutoff: sample.referenceDate).value?.workHours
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
