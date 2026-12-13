import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeSubscriptionCurrencyTests {
    @Test func unknownOriginalCurrencyRoundtripsIndependentlyOfReportingCurrency() async throws {
        let fixture = try NativeLedgerFixture()
        let plan = try NativeSubscriptionOwnerTests().annual(fixture)
        let terms = try SubscriptionTerms(
            id: plan.terms[0].id, metadata: plan.terms[0].metadata,
            subscription: plan.terms[0].subscription, effective: plan.terms[0].effective, currency: .usd,
            charge: .init())
        let unknown = try SubscriptionPlan(
            subscription: plan.subscription, rule: plan.rule, recurrences: plan.recurrences,
            terms: [terms], access: [], reportingCurrency: .eur, horizon: plan.horizon)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("subscription-original-currency.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let before = try await repository.read(spaceID: fixture.space)
        let prepared = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: unknown, original: nil,
                operationID: UUID(), cutoff: fixture.day, timeZoneIdentifier: "UTC"), read: before,
            deviceID: fixture.device, at: fixture.instant)
        _ = try await repository.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let read = try await reopened.read(spaceID: fixture.space)
        let restored = try LedgerRestore.rebuild(read.ledger, destination: .init())
        #expect(read.ledger.planning.subscriptions[0].terms[0].currency == .usd)
        #expect(restored.book.planning.subscriptions[0].terms[0].currency == .usd)
        #expect(read.ledger.planning.subscriptions[0].reportingCurrency == .eur)
        #expect(prepared.calculation.value?.normalizedMonthly.target == nil)
        #expect(!prepared.calculation.gaps.isEmpty)
    }
    @Test func originalAmountCannotBeRelabeledAsAChangedCurrency() throws {
        let fixture = try NativeLedgerFixture()
        let term = try NativeSubscriptionOwnerTests().annual(fixture).terms[0]
        #expect(throws: DomainValidationError.currencyMismatch) {
            try SubscriptionTerms(
                metadata: term.metadata, subscription: term.subscription,
                effective: term.effective, currency: .usd, charge: term.charge)
        }
    }
}
