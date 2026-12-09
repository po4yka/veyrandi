import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeSubscriptionSameDayTests {
    @Test func firstDayAnnualCorrectionRetainsRetiredHistoryAndAccepts180Once() async throws {
        let fixture = try NativeLedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 15)
        let instant = try #require(ISO8601DateFormatter().date(from: "2026-10-14T21:00:00Z"))
        let editInstant = instant.addingTimeInterval(60)
        let acceptanceInstant = editInstant.addingTimeInterval(3)
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "same-day.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        let source = try await repository.read(spaceID: fixture.space)
        let plan = try annual(fixture, day: day, instant: instant)
        let first = try NativeSubscriptionPreparation.prepare(
            .init(proposed: plan, original: nil, operationID: UUID(), cutoff: day, timeZoneIdentifier: "Asia/Tbilisi"),
            read: source, deviceID: fixture.device, at: instant)
        let installed = try await repository.commit(first.command, expectedBasis: first.expectedBasis, at: instant).read
        let original = try #require(installed.ledger.planning.subscriptions.first)
        let money = try Money("180", currency: .eur)
        let priceID = EntityID<SubscriptionTerms>(), recurrenceID = EntityID<RecurrenceTerms>()
        let proposal = try NativeSubscriptionEditing.datedChange(
            original,
            change: .init(
                name: original.subscription.name, currency: .eur,
                charge: .init(low: money, target: money, high: money), settings: original.recurrences[0].terms.settings,
                anchor: day, dates: original.horizon, priceID: priceID, recurrenceID: recurrenceID), at: editInstant)
        let operationID = UUID()
        let review = NativeSubscriptionReview(
            proposed: proposal, original: original, operationID: operationID,
            cutoff: day, timeZoneIdentifier: "Asia/Tbilisi")
        let correction = try NativeSubscriptionPreparation.prepare(
            review, read: installed, deviceID: fixture.device, at: editInstant)
        #expect(correction.command.identity.operationID == operationID)
        #expect(correction.expectedBasis == installed.basis)
        #expect(correction.review.preparedAt == editInstant)
        #expect(correction.review.original == original)
        let accepted = try await repository.commit(
            correction.command, expectedBasis: correction.expectedBasis, at: acceptanceInstant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let after = try await reopened.read(spaceID: fixture.space)
        #expect(after == accepted.read)
        let owner = try #require(after.ledger.planning.subscriptions.first)
        #expect(after.ledger.planning.subscriptions.count == 1)
        #expect(owner.subscription.id == original.subscription.id)
        #expect(owner.terms.map(\.id) == [original.terms[0].id, priceID])
        #expect(owner.recurrences.map { $0.terms.id } == [original.recurrences[0].terms.id, recurrenceID])
        #expect(owner.terms[0].metadata.state == .trashed(removedAt: editInstant))
        #expect(owner.recurrences[0].terms.metadata.state == .trashed(removedAt: editInstant))
        let calculation = try NativeSubscriptionPreparation.evaluate(owner, read: after, cutoff: day)
        let value = try #require(calculation.value)
        #expect(value.scheduled.target?.value == ExactRational(try ExactDecimal("180")))
        #expect(value.normalizedMonthly.target?.value == ExactRational(try ExactDecimal("15")))
        #expect(value.actual.value == .zero)
        #expect(after.ledger.events.isEmpty)
        #expect(
            try after.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: day).basis
                == .anchored(Money("500", currency: .eur)))
        let duplicate = try await reopened.commit(
            correction.command, expectedBasis: correction.expectedBasis, at: acceptanceInstant)
        #expect(duplicate.application.replayed)
        #expect(duplicate.read == after)
    }
    @Test func newRemovedChildrenAndWrongRetirementInstantRemainRejected() throws {
        let fixture = try NativeLedgerFixture()
        let base = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let plan = try annual(fixture, day: fixture.day, instant: fixture.instant)
        let removed = try RecordMetadata(
            spaceID: fixture.space, createdAt: fixture.instant,
            state: .trashed(removedAt: fixture.instant))
        let term = plan.terms[0]
        let removedTerm = try SubscriptionTerms(
            id: term.id, metadata: removed, subscription: term.subscription,
            effective: term.effective, currency: term.currency, charge: term.charge)
        let invalid = try SubscriptionPlan(
            subscription: plan.subscription, rule: plan.rule, recurrences: plan.recurrences,
            terms: [removedTerm], access: [], reportingCurrency: .eur, horizon: plan.horizon)
        #expect(throws: DomainValidationError.invalidState("direct removed record")) {
            try NativeSubscriptionOwnerTests().ownerCommand(
                invalid, original: nil, read: fixture.read(base), fixture: fixture)
        }
        let creation = try NativeSubscriptionOwnerTests().ownerCommand(
            plan, original: nil, read: fixture.read(base), fixture: fixture)
        let installed = try base.applying(creation, at: fixture.instant).book
        let original = installed.planning.subscriptions[0]
        let changed = try change(original, amount: "180", from: fixture.day, at: fixture.instant.addingTimeInterval(1))
        #expect(throws: DomainValidationError.invalidState("subscription child retirement instant")) {
            try NativeSubscriptionOwnerTests().ownerCommand(
                changed, original: original, read: fixture.read(installed), fixture: fixture)
        }
        #expect(installed.planning.subscriptions == [original])
        #expect(installed.events.isEmpty)
    }
    @Test func laterCorrectionsPreserveAlreadyRetiredChildrenAndRoundTripThem() throws {
        let fixture = try NativeLedgerFixture()
        let base = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let plan = try annual(fixture, day: fixture.day, instant: fixture.instant)
        let creation = try NativeSubscriptionOwnerTests().ownerCommand(
            plan, original: nil, read: fixture.read(base), fixture: fixture)
        let installed = try base.applying(creation, at: fixture.instant).book
        let original = installed.planning.subscriptions[0]
        let first = try change(original, amount: "180", from: fixture.day, at: fixture.instant)
        let command = try NativeSubscriptionOwnerTests().ownerCommand(
            first, original: original, read: fixture.read(installed), fixture: fixture)
        let corrected = try installed.applying(command, at: fixture.instant).book
        let source = corrected.planning.subscriptions[0]
        let future = try change(source, amount: "190", from: fixture.day.adding(days: 1), at: fixture.instant)
        let next = try NativeSubscriptionOwnerTests().ownerCommand(
            future, original: source, read: fixture.read(corrected), fixture: fixture)
        let accepted = try corrected.applying(next, at: fixture.instant).book
        let owner = accepted.planning.subscriptions[0]
        #expect(owner.terms.count == 3)
        #expect(owner.recurrences.count == 3)
        #expect(owner.terms[0].id == original.terms[0].id)
        #expect(owner.terms[0].metadata.state == source.terms[0].metadata.state)
        #expect(owner.recurrences[0].terms.metadata.state == source.recurrences[0].terms.metadata.state)
        let archive = try LedgerArchive.decode(LedgerArchive.encode(accepted), spaceID: fixture.space)
        #expect(archive == accepted)
        let restored = try LedgerRestore.rebuild(archive, destination: .init()).book.planning.subscriptions[0]
        #expect(restored.terms[0].metadata.state == owner.terms[0].metadata.state)
        #expect(restored.recurrences[0].terms.metadata.state == owner.recurrences[0].terms.metadata.state)
        let old = owner.terms[0]
        let revived = try SubscriptionTerms(
            id: old.id,
            metadata: .init(
                spaceID: fixture.space, revision: old.metadata.revision, createdAt: old.metadata.createdAt,
                updatedAt: fixture.instant),
            subscription: old.subscription, effective: old.effective, currency: old.currency, charge: old.charge)
        let removedReplacements = try owner.terms.dropFirst().map { term in
            try SubscriptionTerms(
                id: term.id,
                metadata: .init(
                    spaceID: fixture.space, revision: term.metadata.revision, createdAt: term.metadata.createdAt,
                    updatedAt: fixture.instant, state: .trashed(removedAt: fixture.instant)),
                subscription: term.subscription, effective: term.effective, currency: term.currency, charge: term.charge
            )
        }
        let revival = try SubscriptionPlan(
            subscription: owner.subscription, rule: owner.rule, recurrences: owner.recurrences,
            terms: [revived] + removedReplacements, access: owner.access, reportingCurrency: owner.reportingCurrency,
            horizon: owner.horizon)
        #expect(throws: DomainValidationError.invalidState("retired subscription child state")) {
            try NativeSubscriptionOwnerTests().ownerCommand(
                revival, original: owner, read: fixture.read(accepted), fixture: fixture)
        }
        #expect(accepted.events.isEmpty)
    }
    private func change(
        _ original: SubscriptionPlan, amount: String, from: FinancialDate, at instant: Date
    ) throws -> SubscriptionPlan {
        let money = try Money(amount, currency: .eur)
        return try NativeSubscriptionEditing.datedChange(
            original,
            change: .init(
                name: original.subscription.name, currency: .eur,
                charge: .init(low: money, target: money, high: money),
                settings: try #require(original.recurrences.last).terms.settings,
                anchor: original.horizon.start, dates: .init(start: from, end: original.horizon.end), priceID: .init(),
                recurrenceID: .init()), at: instant)
    }
    private func annual(_ fixture: NativeLedgerFixture, day: FinancialDate, instant: Date) throws -> SubscriptionPlan {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: instant)
        let horizon = try FinancialDateRange(start: day, end: day.adding(days: 364))
        let recurrence = try RecurrenceTerms(
            metadata: metadata, effective: horizon,
            settings: .init(
                schedule: .yearly(every: 1, month: day.month, day: day.day),
                clock: .init(timeZoneIdentifier: "Asia/Tbilisi")))
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Same-day service", terms: [.init(spaceID: fixture.space, id: recurrence.id)])
        let subscription = try Subscription(
            metadata: metadata, name: "Same-day service", recurrence: .init(spaceID: fixture.space, id: rule.id))
        let money = try Money("120", currency: .eur)
        let terms = try SubscriptionTerms(
            metadata: metadata, subscription: .init(spaceID: fixture.space, id: subscription.id),
            effective: horizon, currency: .eur, charge: .init(low: money, target: money, high: money))
        return try .init(
            subscription: subscription, rule: rule, recurrences: [.init(terms: recurrence, anchor: day)],
            terms: [terms],
            access: [], reportingCurrency: .eur, horizon: horizon)
    }
}
