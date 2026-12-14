import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeSubscriptionHistoryTests {
    @Test func datedTermsAndTrackingStatesReopenAsOneOwnerWithNoPaidCharge() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("subscription-history.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        var read = try await save(
            NativeSubscriptionOwnerTests().annual(fixture), original: nil, repository: repository, fixture: fixture)
        let first = try #require(read.ledger.planning.subscriptions.first)
        let from = try fixture.day.adding(days: 30)
        let money = try Money("180", currency: .eur)
        let changed = try NativeSubscriptionEditing.datedChange(
            first,
            change: .init(
                name: "Annual revised", currency: .eur,
                charge: .init(low: money, target: money, high: money), settings: first.recurrences[0].terms.settings,
                anchor: fixture.day, dates: .init(start: from, end: first.horizon.end), priceID: .init(),
                recurrenceID: .init()), at: fixture.instant)
        read = try await save(changed, original: first, repository: repository, fixture: fixture)
        var owner = try #require(read.ledger.planning.subscriptions.first)
        let cost = try NativeSubscriptionPreparation.evaluate(owner, read: read, cutoff: from)
        #expect(cost.value?.scheduled.target?.value == ExactRational(try ExactDecimal("120")))
        #expect(cost.value?.normalizedMonthly.target?.value == ExactRational(try ExactDecimal("15")))
        let actions: [NativeSubscriptionLifecycle] = [
            .pause(owner.horizon), .resume(fixture.day), .end(from), .archive, .restore,
        ]
        for action in actions {
            let proposed = try NativeSubscriptionEditing.lifecycle(owner, action: action, at: fixture.instant)
            read = try await save(proposed, original: owner, repository: repository, fixture: fixture)
            let reopened = try SwiftDataLedgerRepository(
                storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
            #expect(try await reopened.read(spaceID: fixture.space) == read)
            owner = try #require(read.ledger.planning.subscriptions.first)
            #expect(owner.subscription.id == first.subscription.id)
            #expect(owner.terms.map(\.id).contains(first.terms[0].id))
            #expect(read.ledger.events.isEmpty)
        }
        let restored = try LedgerRestore.rebuild(
            LedgerArchive.decode(LedgerArchive.encode(read.ledger), spaceID: fixture.space), destination: .init())
        #expect(restored.book.planning.subscriptions[0].terms.count == 2)
        #expect(restored.book.planning.subscriptions[0].rule.terms.count == 2)
        #expect(restored.book.journal.isEmpty)
        #expect(restored.book.execution.importedReceipts.count == read.ledger.journal.count)
        #expect(read.ledger.planning.subscriptions.count == 1)
        #expect(
            try read.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: from).basis
                == .anchored(try Money("500", currency: .eur)))
    }

    @Test func unknownChargeIsAVisibleGapAndRetainedChildIdentitiesCannotBeDiscarded() throws {
        let fixture = try NativeLedgerFixture()
        let original = try NativeSubscriptionOwnerTests().annual(fixture)
        let terms = try SubscriptionTerms(
            id: original.terms[0].id, metadata: original.terms[0].metadata,
            subscription: original.terms[0].subscription, effective: original.terms[0].effective, currency: .eur,
            charge: .init())
        let unknown = try SubscriptionPlan(
            subscription: original.subscription, rule: original.rule,
            recurrences: original.recurrences, terms: [terms], access: [], reportingCurrency: .eur,
            horizon: original.horizon)
        let empty = try LedgerBook(spaceID: fixture.space)
        let result = try NativeSubscriptionPreparation.evaluate(unknown, read: fixture.read(empty), cutoff: fixture.day)
        #expect(result.value?.scheduled.target == nil)
        #expect(result.value?.normalizedMonthly.target == nil)
        #expect(result.value?.actual.value == .zero)
        #expect(!result.gaps.isEmpty)
        let owned = try empty.applying(
            NativeSubscriptionOwnerTests().ownerCommand(
                original, original: nil, read: fixture.read(empty), fixture: fixture), at: fixture.instant
        ).book
        let other = try SubscriptionTerms(
            metadata: terms.metadata, subscription: terms.subscription,
            effective: terms.effective, currency: .eur, charge: terms.charge)
        let replaced = try SubscriptionPlan(
            subscription: original.subscription, rule: original.rule,
            recurrences: original.recurrences, terms: [other], access: [], reportingCurrency: .eur,
            horizon: original.horizon)
        #expect(throws: DomainValidationError.invalidState("retained subscription identities")) {
            try NativeSubscriptionPreparation.prepare(
                .init(
                    proposed: replaced, original: original,
                    operationID: UUID(), cutoff: fixture.day, timeZoneIdentifier: "UTC"), read: fixture.read(owned),
                deviceID: fixture.device,
                at: fixture.instant)
        }
    }
    @Test(arguments: [ServiceIntervalKind.trial, .prepaid])
    func declaredAccessSurvivesTheArchiveWithoutClaimingPayment(kind: ServiceIntervalKind) throws {
        let fixture = try NativeLedgerFixture()
        let plan = try NativeSubscriptionOwnerTests().annual(fixture)
        let interval = try ServiceInterval(
            metadata: plan.subscription.metadata,
            subscription: .init(spaceID: fixture.space, id: plan.subscription.id),
            dates: .init(start: fixture.day, end: fixture.day.adding(days: 6)), kind: kind)
        let declared = try SubscriptionPlan(
            subscription: plan.subscription, rule: plan.rule,
            recurrences: plan.recurrences, terms: plan.terms, access: [interval], reportingCurrency: .eur,
            horizon: plan.horizon)
        let book = try LedgerBook(spaceID: fixture.space).applying(
            NativeSubscriptionOwnerTests().ownerCommand(
                declared, original: nil, read: fixture.read(LedgerBook(spaceID: fixture.space)), fixture: fixture),
            at: fixture.instant
        ).book
        let roundtrip = try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space)
        #expect(roundtrip == book)
        let accepted = try #require(roundtrip.planning.subscriptions.first)
        let calculation = try NativeSubscriptionPreparation.evaluate(
            accepted, read: fixture.read(roundtrip), cutoff: fixture.day)
        let value = try #require(calculation.value)
        #expect(value.actual.value == .zero)
        #expect(value.trialDays == (kind == .trial ? 7 : 0))
        #expect(value.activeDays == (kind == .trial ? 0 : 7))
        #expect(
            value.normalizedMonthly.target?.value == (kind == .trial ? .zero : ExactRational(try ExactDecimal("10"))))
        let remapped = try LedgerRestore.rebuild(roundtrip, destination: .init()).book.planning.subscriptions[0]
        #expect(remapped.access[0].id != interval.id)
        #expect(remapped.access[0].subscription.id == remapped.subscription.id)
        #expect(remapped.access[0].kind == kind)
    }

    private func save(
        _ plan: SubscriptionPlan, original: SubscriptionPlan?, repository: SwiftDataLedgerRepository,
        fixture: NativeLedgerFixture
    ) async throws -> FinancialEngineRead {
        let before = try await repository.read(spaceID: fixture.space)
        let prepared = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: plan, original: original,
                operationID: UUID(), cutoff: fixture.day, timeZoneIdentifier: "UTC"), read: before,
            deviceID: fixture.device, at: fixture.instant)
        return try await repository.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: fixture.instant)
            .read
    }
}
