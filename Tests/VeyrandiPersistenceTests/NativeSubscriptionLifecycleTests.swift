import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeSubscriptionLifecycleTests {
    @Test func datedPriceAndLocalLifecycleRetainHistoricalIdentityWithoutPayment() async throws {
        let fixture = try NativeLedgerFixture()
        let original = try NativeSubscriptionOwnerTests().annual(fixture)
        let from = try fixture.day.adding(days: 30)
        let charge = try Money("180", currency: .eur)
        let changed = try NativeSubscriptionEditing.datedChange(
            original,
            change: .init(
                name: "Changed annual service", currency: .eur,
                charge: .init(low: charge, target: charge, high: charge),
                settings: original.recurrences[0].terms.settings, anchor: fixture.day,
                dates: .init(start: from, end: original.horizon.end), priceID: .init(), recurrenceID: .init()),
            at: fixture.instant)
        #expect(changed.terms[0].id == original.terms[0].id)
        #expect(changed.terms[0].effective.end == (try from.adding(days: -1)))
        #expect(changed.recurrences[0].terms.id == original.recurrences[0].terms.id)
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let owned = try setup.applying(
            NativeSubscriptionOwnerTests().ownerCommand(
                original, original: nil, read: fixture.read(setup), fixture: fixture), at: fixture.instant
        ).book
        let reviewed = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: changed, original: owned.planning.subscriptions[0], operationID: UUID(), cutoff: from,
                timeZoneIdentifier: "UTC"),
            read: fixture.read(owned), deviceID: fixture.device, at: fixture.instant.addingTimeInterval(30 * 86400))
        #expect(reviewed.calculation.value?.normalizedMonthly.target?.value == ExactRational(try ExactDecimal("15")))
        #expect(reviewed.calculation.value?.scheduled.target?.value == ExactRational(try ExactDecimal("120")))
        let pause = try NativeSubscriptionEditing.lifecycle(
            original, action: .pause(original.horizon), at: fixture.instant)
        let read = try fixture.read(setup)
        let paused = try NativeSubscriptionPreparation.evaluate(pause, read: read, cutoff: fixture.day)
        #expect(paused.value?.scheduled.target?.value == .zero)
        #expect(paused.value?.normalizedMonthly.target?.value == ExactRational(try ExactDecimal("10")))
        let resumed = try NativeSubscriptionEditing.lifecycle(pause, action: .resume(fixture.day), at: fixture.instant)
        #expect(
            try NativeSubscriptionPreparation.evaluate(resumed, read: read, cutoff: fixture.day).value?.scheduledDates
                == [fixture.day])
        let ended = try NativeSubscriptionEditing.lifecycle(changed, action: .end(from), at: fixture.instant)
        let endCost = try NativeSubscriptionPreparation.evaluate(ended, read: read, cutoff: from.adding(days: 1))
        #expect(endCost.value?.normalizedMonthly.target?.value == .zero)
        let archived = try NativeSubscriptionEditing.lifecycle(ended, action: .archive, at: fixture.instant)
        #expect(archived.subscription.metadata.state == .archived)
        #expect(archived.terms.map(\.id) == ended.terms.map(\.id))
        let restored = try NativeSubscriptionEditing.lifecycle(archived, action: .restore, at: fixture.instant)
        #expect(restored.subscription.metadata.state == .active)
        #expect(restored.terms == archived.terms)
        #expect(
            try NativeSubscriptionPreparation.evaluate(restored, read: read, cutoff: from.adding(days: 1)).value?.actual
                .value == .zero)
    }
}
