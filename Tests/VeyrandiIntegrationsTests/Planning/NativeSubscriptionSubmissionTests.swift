import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@MainActor
struct NativeSubscriptionSubmissionTests {
    @Test func retryAndExplicitDiscardOwnTheirRetainedReviewAndAcceptedCash() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let read = try #require(fixture.session.financialRead)
        let plan = try annual(fixture)
        let review = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: plan, original: nil,
                operationID: UUID(), cutoff: fixture.day, timeZoneIdentifier: "UTC"), read: read,
            deviceID: fixture.device, at: fixture.instant)
        let model = NativeSubscriptionSubmission(ledger: fixture.session)
        #expect(model.prepare(review))
        fixture.fault.enabled.withLock { $0 = true }
        await model.submit(at: fixture.instant)
        #expect(!model.saved)
        #expect(model.pending == review)
        #expect(model.failure == .save)
        #expect(fixture.session.book?.planning.subscriptions.isEmpty == true)
        #expect(await model.reviewAgain())
        #expect(model.pending == nil)
        fixture.fault.enabled.withLock { $0 = false }
        let fresh = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: plan, original: nil,
                operationID: UUID(), cutoff: fixture.day, timeZoneIdentifier: "UTC"),
            read: try #require(fixture.session.financialRead),
            deviceID: fixture.device, at: fixture.instant)
        #expect(model.prepare(fresh))
        await model.submit(at: fixture.instant)
        #expect(model.saved)
        #expect(model.failure == nil)
        #expect(model.accepted?.subscription.id == plan.subscription.id)
        #expect(fixture.session.book?.planning.subscriptions.count == 1)
        #expect(fixture.session.book?.events.isEmpty == true)
        let recorded = try await fixture.repository.read(spaceID: fixture.session.spaceID)
        #expect(recorded.ledger.planning.subscriptions.first == model.accepted)
        #expect(
            recorded.ledger.journal.filter {
                $0.command.operations.contains { if case .reviewedSubscription = $0 { true } else { false } }
            }.count == 1)
    }
    private func annual(_ fixture: NativePlanningSubmissionFixture) throws -> SubscriptionPlan {
        let metadata = try RecordMetadata(spaceID: fixture.session.spaceID, createdAt: fixture.instant)
        let dates = try FinancialDateRange(start: fixture.day, end: fixture.day.adding(days: 364))
        let recurrence = try RecurrenceTerms(
            metadata: metadata, effective: dates,
            settings: .init(
                schedule: .yearly(every: 1, month: fixture.day.month, day: fixture.day.day),
                clock: .init(timeZoneIdentifier: "UTC")))
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Annual", terms: [.init(spaceID: fixture.session.spaceID, id: recurrence.id)])
        let owner = try Subscription(
            metadata: metadata, name: "Annual", recurrence: .init(spaceID: fixture.session.spaceID, id: rule.id))
        let money = try Money("120", currency: .eur)
        let terms = try SubscriptionTerms(
            metadata: metadata, subscription: .init(spaceID: fixture.session.spaceID, id: owner.id), effective: dates,
            currency: .eur,
            charge: .init(low: money, target: money, high: money))
        return try .init(
            subscription: owner, rule: rule, recurrences: [.init(terms: recurrence, anchor: fixture.day)],
            terms: [terms], access: [], reportingCurrency: .eur, horizon: dates)
    }
}
