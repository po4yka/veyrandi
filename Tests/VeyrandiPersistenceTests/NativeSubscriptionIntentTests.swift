import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeSubscriptionIntentTests {
    @Test func retainedIntentHasOneExactClockSourceAndReplayBeforeDateFreshness() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("subscription-intent.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let before = try await repository.read(spaceID: fixture.space)
        let instant = fixture.instant.addingTimeInterval(21 * 3600)
        let nextUTCDateSameCapturedDay = fixture.instant.addingTimeInterval(25 * 3600)
        let review = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: NativeSubscriptionOwnerTests().annual(fixture),
                original: nil, operationID: UUID(), cutoff: fixture.day, timeZoneIdentifier: "America/New_York"),
            read: before, deviceID: fixture.device, at: instant)
        #expect(review.review.cutoff == fixture.day)
        #expect(review.review.timeZoneIdentifier == "America/New_York")
        #expect(review.review.basis == before.basis)
        let accepted = try await repository.commit(
            review.command, expectedBasis: review.expectedBasis, at: nextUTCDateSameCapturedDay)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let stored = try await reopened.read(spaceID: fixture.space)
        #expect(stored.ledger.journal[0].command == review.command)
        let later = nextUTCDateSameCapturedDay.addingTimeInterval(2 * 86400)
        let replay = try await reopened.commit(review.command, expectedBasis: review.expectedBasis, at: later)
        #expect(replay.application.replayed)
        #expect(replay.application.result == accepted.application.result)
        #expect(replay.read.ledger.planning.subscriptions.count == 1)
        let oldClock = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: NativeSubscriptionOwnerTests().annual(fixture),
                original: nil, operationID: UUID(), cutoff: fixture.day, timeZoneIdentifier: "UTC"),
            read: before, deviceID: fixture.device, at: instant)
        #expect(throws: DomainValidationError.conflict) {
            try before.ledger.applying(oldClock.command, at: nextUTCDateSameCapturedDay)
        }
    }
    @Test func wrongOriginalOrReviewBasisNeverChangesAnOwner() throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space)
        let read = try fixture.read(book)
        let plan = try NativeSubscriptionOwnerTests().annual(fixture)
        let forged = try ReviewedSubscriptionOwner(
            plan: plan, original: plan, basis: read.basis,
            cutoff: fixture.day, timeZoneIdentifier: "UTC", preparedAt: fixture.instant)
        let command = try fixture.command("forged original", [.reviewedSubscription(forged)])
        #expect(throws: DomainValidationError.conflict) { try book.applying(command, at: fixture.instant) }
    }
    @Test func retainedEnvelopeRejectsADifferentTrustedStoreBasis() throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space)
        let read = try fixture.read(book)
        let prepared = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: NativeSubscriptionOwnerTests().annual(fixture), original: nil,
                operationID: UUID(), cutoff: fixture.day, timeZoneIdentifier: "UTC"),
            read: read, deviceID: fixture.device, at: fixture.instant)
        let wrongStore = try CalculationReadBasis(
            spaceID: read.basis.spaceID, principal: read.basis.principal, storeID: UUID(),
            storeGeneration: read.basis.storeGeneration, accessRevision: read.basis.accessRevision)
        #expect(throws: DomainValidationError.conflict) {
            try NativeReviewedLedgerCommand(
                command: prepared.command, basis: wrongStore, units: [], preparedAt: fixture.instant)
        }
    }
    @Test func reviewedClockAndUnknownCurrencyArePartOfThePayloadDigest() throws {
        let fixture = try NativeLedgerFixture()
        let read = try fixture.read(LedgerBook(spaceID: fixture.space))
        let plan = try NativeSubscriptionOwnerTests().annual(fixture)
        let identity = UUID()
        func prepare(_ value: SubscriptionPlan, zone: String) throws -> NativeSubscriptionPrepared {
            try NativeSubscriptionPreparation.prepare(
                .init(
                    proposed: value, original: nil, operationID: identity,
                    cutoff: fixture.day, timeZoneIdentifier: zone),
                read: read, deviceID: fixture.device, at: fixture.instant.addingTimeInterval(21 * 3600))
        }
        let utc = try prepare(plan, zone: "UTC")
        let newYork = try prepare(plan, zone: "America/New_York")
        #expect(utc.command.identity.payloadDigest != newYork.command.identity.payloadDigest)
        func unknown(_ currency: Currency) throws -> SubscriptionPlan {
            let term = plan.terms[0]
            let unknown = try SubscriptionTerms(
                id: term.id, metadata: term.metadata, subscription: term.subscription,
                effective: term.effective, currency: currency, charge: .init())
            return try .init(
                subscription: plan.subscription, rule: plan.rule, recurrences: plan.recurrences,
                terms: [unknown], access: [], reportingCurrency: .eur, horizon: plan.horizon)
        }
        let euro = try prepare(unknown(.eur), zone: "UTC")
        let dollar = try prepare(unknown(.usd), zone: "UTC")
        #expect(euro.command.identity.payloadDigest != dollar.command.identity.payloadDigest)
    }

}
