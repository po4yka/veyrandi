import Foundation
import Testing
import VeyrandiCore

struct SubscriptionActualAssociationTests {
    private struct Case {
        let fixture: RemainingSubscriptionFixture
        let space: SpaceID
        let part: EventComponent
        let ledger: LedgerBook

        init(charge chargeCounterparty: EntityID<Counterparty>?) throws {
            fixture = try RemainingSubscriptionFixture()
            let finance = fixture.finance
            let space = finance.metadata.spaceID
            self.space = space
            let money = try Money("100", currency: .usd)
            let part = try EventComponent(
                metadata: finance.metadata, purpose: .expense, amount: money,
                counterparty: chargeCounterparty.map { .init(spaceID: space, id: $0) })
            self.part = part
            let movement = try AccountMovement(
                metadata: finance.metadata, component: .init(spaceID: space, id: part.id), unit: finance.unit,
                amount: money.negated())
            let event = try LedgerEvent(
                metadata: finance.metadata,
                dates: DateRoles(financialDate: finance.day, recordedAt: finance.metadata.createdAt),
                content: LedgerEventContent(components: [part], movements: [movement]))
            ledger = try LedgerBook(
                spaceID: space, accounts: [finance.account], units: [finance.unit], openings: [finance.opening],
                events: [event],
                catalog: LedgerCatalog(
                    counterparties: chargeCounterparty.map {
                        [try Counterparty(id: $0, metadata: finance.metadata, name: "Merchant")]
                    } ?? []))
        }

        /// The evaluated subscription keeps the identifier of the fixture, which owns the price terms.
        func subscription(
            _ name: String, counterparty: EntityID<Counterparty>?, evaluated: Bool = true
        ) throws -> Subscription {
            try Subscription(
                id: evaluated ? fixture.subscription.id : EntityID(),
                metadata: fixture.finance.metadata, name: name, recurrence: fixture.subscription.recurrence,
                counterparty: counterparty.map { .init(spaceID: space, id: $0) })
        }

        func link(
            _ subscription: Subscription, share: String, trashed: Bool = false
        ) throws -> SubscriptionActualLink {
            let metadata = fixture.finance.metadata
            return try SubscriptionActualLink(
                metadata: trashed
                    ? RecordMetadata(
                        spaceID: space, createdAt: metadata.createdAt, state: .trashed(removedAt: metadata.createdAt))
                    : metadata,
                subscription: .init(spaceID: space, id: subscription.id), actual: .init(spaceID: space, id: part.id),
                share: Money(share, currency: .usd))
        }

        func evaluate(
            _ subscription: Subscription, subscriptions: [Subscription], links: [SubscriptionActualLink]
        ) throws -> FinancialCalculationResult<SubscriptionCostCalculation> {
            var records = fixture.input().records
            records.subscriptions = subscriptions
            records.actualLinks = links
            let input = SubscriptionCostInput(
                subscription: subscription, rule: fixture.rule, period: fixture.period, ledger: ledger,
                records: records)
            return try SubscriptionCostEngine.evaluate(input, context: fixture.context, current: fixture.finance.basis)
        }
    }

    @Test func trashedLinkWhoseActualChangedCounterpartyDoesNotFailEvaluation() throws {
        let changed = try Case(charge: EntityID<Counterparty>())
        let owner = try changed.subscription("Service", counterparty: EntityID<Counterparty>())
        let link = try changed.link(owner, share: "60", trashed: true)
        let result = try changed.evaluate(owner, subscriptions: [owner], links: [link])
        #expect(result.value?.actual.value == .zero)
    }

    @Test func subscriptionWithoutCounterpartyAcceptsAPaymentWithOne() throws {
        let charge = try Case(charge: EntityID<Counterparty>())
        let owner = try charge.subscription("Service", counterparty: nil)
        let link = try charge.link(owner, share: "60")
        let result = try charge.evaluate(owner, subscriptions: [owner], links: [link])
        #expect(result.value?.actual.value == ExactRational(try ExactDecimal("60")))
    }

    @Test func subscriptionWithACounterpartyRejectsADifferentOrMissingOne() throws {
        let expected = EntityID<Counterparty>()
        for charge in [EntityID<Counterparty>(), nil] {
            let other = try Case(charge: charge)
            let owner = try other.subscription("Service", counterparty: expected)
            let link = try other.link(owner, share: "60")
            #expect(throws: DomainValidationError.invalidValue("subscription actual association")) {
                try other.evaluate(owner, subscriptions: [owner], links: [link])
            }
        }
        let match = try Case(charge: expected)
        let matching = try match.subscription("Service", counterparty: expected)
        let link = try match.link(matching, share: "60")
        let result = try match.evaluate(matching, subscriptions: [matching], links: [link])
        #expect(result.value?.actual.value == ExactRational(try ExactDecimal("60")))
    }

    @Test func badLinkOfAnotherSubscriptionDoesNotFailThisOne() throws {
        let charge = try Case(charge: EntityID<Counterparty>())
        let owner = try charge.subscription("Service", counterparty: nil)
        let other = try charge.subscription("Other", counterparty: EntityID<Counterparty>(), evaluated: false)
        let links = try [charge.link(owner, share: "60"), charge.link(other, share: "10")]
        let result = try charge.evaluate(owner, subscriptions: [owner, other], links: links)
        #expect(result.value?.actual.value == ExactRational(try ExactDecimal("60")))
    }
}
