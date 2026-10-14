import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeCurrencyStoreTests {
    @Test func cancelledChoiceBeforeAcceptanceLeavesNoSavedCurrency() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = try SwiftDataCurrencyStore(storeURL: directory.appending(path: "currency.sqlite"))
        let operation = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await store.chooseReportingCurrency(.usd, expectedRevision: .initial)
        }
        await #expect(throws: CancellationError.self) { try await operation.value }
        #expect(try await store.read().reportingCurrency == nil)
        #expect(try await store.read().revision == .initial)
    }

    @Test func correctionIsExplicitHistoryIsRetainedAndOriginalReplayDoesNotReactivateIt() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = try SwiftDataCurrencyStore(storeURL: directory.appending(path: "currency.sqlite"))
        let old = try manual("0.35")
        let first = try await store.retainManualRate(old, expectedRevision: .initial)
        let proposed = try manual("0.36")
        await #expect(throws: DomainValidationError.conflict) {
            try await store.retainManualRate(proposed, expectedRevision: first.revision)
        }
        let correction = try NativeManualRateFact(basis: proposed.basis, replacesID: old.basis.id)
        let accepted = try await store.retainManualRate(correction, expectedRevision: first.revision)
        #expect(accepted.facts == [old, correction])
        #expect(accepted.activeRates == [correction.basis])
        #expect(try await store.retainManualRate(old, expectedRevision: .initial) == accepted)
        #expect(try await store.retainManualRate(correction, expectedRevision: first.revision) == accepted)
        let changed = try NativeManualRateFact(
            basis: .manual(pair: old.basis.pair, rate: "0.99", date: old.basis.provenance.date, id: old.basis.id))
        await #expect(throws: DomainValidationError.conflict) {
            try await store.retainManualRate(changed, expectedRevision: accepted.revision)
        }
        let staleReplacement = try NativeManualRateFact(basis: manual("0.37").basis, replacesID: old.basis.id)
        await #expect(throws: DomainValidationError.conflict) {
            try await store.retainManualRate(staleReplacement, expectedRevision: accepted.revision)
        }
        let wrongDate = try NativeManualRateFact(
            basis: .manual(pair: old.basis.pair, rate: "0.37", date: old.basis.provenance.date.adding(days: 1)),
            replacesID: correction.basis.id)
        await #expect(throws: DomainValidationError.conflict) {
            try await store.retainManualRate(wrongDate, expectedRevision: accepted.revision)
        }
        #expect(try await store.read() == accepted)
        let reopened = try SwiftDataCurrencyStore(storeURL: directory.appending(path: "currency.sqlite"))
        #expect(try await reopened.read() == accepted)
    }

    @Test func failedWritesPreserveChoiceAndAllRateFacts() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "currency.sqlite")
        let writer = try SwiftDataCurrencyStore(storeURL: url)
        let first = try await writer.chooseReportingCurrency(.eur, expectedRevision: .initial)
        let retained = try await writer.retainManualRate(manual("0.35"), expectedRevision: first.revision)
        let readOnly = try SwiftDataCurrencyStore(storeURL: url, storageAllowsSave: false)
        await #expect(throws: (any Error).self) {
            try await readOnly.chooseReportingCurrency(.usd, expectedRevision: retained.revision)
        }
        let addition = try NativeManualRateFact(
            basis: .manual(
                pair: .init(source: .usd, destination: .eur), rate: "0.92",
                date: FinancialDate(year: 2026, month: 10, day: 14)))
        await #expect(throws: (any Error).self) {
            try await readOnly.retainManualRate(addition, expectedRevision: retained.revision)
        }
        #expect(try await writer.read() == retained)
        #expect(try await readOnly.read() == retained)
    }

    @Test func independentStoreChoicesHaveOneAtomicWinner() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "currency.sqlite")
        let first = try SwiftDataCurrencyStore(storeURL: url), second = try SwiftDataCurrencyStore(storeURL: url)
        async let euro = choose(first, .eur)
        async let dollar = choose(second, .usd)
        let outcomes = await [euro, dollar]
        #expect(outcomes.filter { $0 == "accepted" }.count == 1)
        #expect(outcomes.filter { $0 == "conflict" }.count == 1)
        #expect(try await first.read().revision == Revision(1))
    }

    @Test func explicitCurrencyAndExactDatedFactSurviveRealReopen() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "currency.sqlite")
        let store = try SwiftDataCurrencyStore(storeURL: url)
        #expect(try await store.read().reportingCurrency == nil)
        let choice = try await store.chooseReportingCurrency(.eur, expectedRevision: .initial)
        #expect(choice.reportingCurrency == .eur)
        #expect(choice.revision == Revision(1))
        let day = try FinancialDate(year: 2026, month: 10, day: 14)
        let basis = try ExchangeRateBasis.manual(
            pair: .init(source: .gel, destination: .eur), rate: "0.35", date: day,
            observedAt: Date(timeIntervalSince1970: 1_792_000_000))
        let fact = try NativeManualRateFact(basis: basis)
        let accepted = try await store.retainManualRate(fact, expectedRevision: choice.revision)
        #expect(accepted.facts == [fact])
        #expect(accepted.activeRates == [basis])
        #expect(accepted.revision == Revision(2))
        let reopened = try SwiftDataCurrencyStore(storeURL: url)
        #expect(try await reopened.read() == accepted)
        let selected = try ExchangeSelection.select(pair: basis.pair, asOf: day, rates: accepted.activeRates)
        #expect(selected?.multiplier == ExactRational(try ExactDecimal("0.35")))
        #expect(
            try MoneyCalculations.converted(Money("100", currency: .gel), using: basis).money
                == Money("35", currency: .eur))
        #expect(
            try ExchangeSelection.select(pair: basis.pair, asOf: day.adding(days: -1), rates: accepted.activeRates)
                == nil)
    }

    private func manual(_ rate: String) throws -> NativeManualRateFact {
        try .init(
            basis: .manual(
                pair: .init(source: .gel, destination: .eur), rate: rate,
                date: FinancialDate(year: 2026, month: 10, day: 14)))
    }

    private func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func choose(_ store: SwiftDataCurrencyStore, _ currency: Currency) async -> String {
        do {
            _ = try await store.chooseReportingCurrency(currency, expectedRevision: .initial)
            return "accepted"
        } catch DomainValidationError.conflict { return "conflict" } catch { return "unexpected" }
    }
}
