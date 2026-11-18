import Foundation
import Testing
import VeyrandiCore

/// The planning-models scenarios of subscription tracking. Today is 24 September 2026; every expected value is
/// worked out by hand from the prices.
@Suite("Subscription review engine")
struct SubscriptionReviewEngineTests {
    let fixture: NativeSubscriptionPlanFixture

    init() throws { fixture = try NativeSubscriptionPlanFixture() }

    func monthly(
        _ name: String, _ amount: String, day: Int = 22, currency: Currency = .eur
    ) throws -> SubscriptionPlan {
        try fixture.plan(
            name, .monthly(every: 1, day: day), anchor: fixture.day(2026, 9, day), through: fixture.day(2027, 8, 31),
            prices: [price(amount, currency: currency)],
            horizon: .init(start: fixture.day(2026, 9, 1), end: fixture.day(2027, 8, 31)))
    }

    func price(_ amount: String, currency: Currency) throws -> NativeSubscriptionPlanFixture.Price {
        .init(
            first: try fixture.day(2026, 9, 1), last: try fixture.day(2027, 8, 31), amount: amount,
            currency: currency)
    }

    @Test("A monthly renewal without a price change has no decision point")
    func monthlyRenewal() throws {
        let points = try SubscriptionDecisionPoints.evaluate(
            [try monthly("Music streaming", "9.99")], accounts: [], today: fixture.today)
        #expect(points.isEmpty)
    }

    @Test("An announced price change is decided the day before it starts")
    func priceChange() throws {
        let plan = try fixture.plan(
            "Video streaming", .monthly(every: 1, day: 22), anchor: fixture.day(2026, 9, 22),
            through: fixture.day(2027, 8, 31),
            prices: [
                .init(first: fixture.day(2026, 9, 1), last: fixture.day(2026, 11, 21), amount: "12.99"),
                .init(first: fixture.day(2026, 11, 22), last: fixture.day(2027, 8, 31), amount: "15.99"),
            ],
            horizon: .init(start: fixture.day(2026, 9, 1), end: fixture.day(2027, 8, 31)))
        let points = try SubscriptionDecisionPoints.evaluate([plan], accounts: [], today: fixture.today)
        #expect(points.count == 1)
        #expect(points.first?.decideBy == (try fixture.day(2026, 11, 21)))
        #expect(
            points.first?.kind
                == .priceChange(
                    old: try fixture.money("12.99"), new: try fixture.money("15.99"),
                    from: try fixture.day(2026, 11, 22)))
        #expect(points.first?.percentChange == 23)
    }

    @Test("A yearly renewal is large and is decided the day before the charge")
    func largeRenewal() throws {
        let plan = try fixture.steady(
            "Software suite", .yearly(every: 1, month: 11, day: 15), "99.00", through: fixture.day(2027, 9, 30),
            anchor: fixture.day(2026, 11, 15))
        let points = try SubscriptionDecisionPoints.evaluate([plan], accounts: [], today: fixture.today)
        #expect(points.map(\.decideBy) == [try fixture.day(2026, 11, 14)])
        let renewal = SubscriptionDecisionKind.largeRenewal(
            charge: try fixture.money("99.00"), day: try fixture.day(2026, 11, 15))
        #expect(points.first?.kind == renewal)
    }

    @Test("An expiring paying account and an ending trial are decision points; an archived plan has none")
    func accountAndTrial() throws {
        let card = try Account(
            metadata: fixture.metadata, name: "Card", type: .credit, expiry: fixture.day(2026, 10, 31))
        let base = try monthly("Cloud storage", "2.99")
        let paid = try with(
            base, profile: SubscriptionProfile(paymentAccount: .init(spaceID: fixture.space, id: card.id)))
        let trial = try ServiceInterval(
            metadata: fixture.metadata, subscription: .init(spaceID: fixture.space, id: base.subscription.id),
            dates: .init(start: fixture.day(2026, 9, 1), end: fixture.day(2026, 10, 10)), kind: .trial)
        let tried = try with(paid, access: [trial])
        let points = try SubscriptionDecisionPoints.evaluate([tried], accounts: [card], today: fixture.today)
        #expect(points.map(\.decideBy) == [try fixture.day(2026, 10, 10), try fixture.day(2026, 10, 31)])
        #expect(points.map(\.kind) == [.trialEnds, .accountExpires(card.id)])
        let archived = try fixture.steady(
            "Old", .monthly(every: 1, day: 22), "1.00", through: fixture.day(2027, 1, 1), state: .archived)
        #expect(try SubscriptionDecisionPoints.evaluate([archived], accounts: [], today: fixture.today).isEmpty)
    }

    @Test("A slot with one other amount differs; two candidates are multiple; no candidate waits, then is not found")
    func chargeCheck() throws {
        let internet = try monthly("Internet", "24.90", day: 2)
        let video = try monthly("Video streaming", "12.99", day: 22)
        let mobile = try monthly("Mobile plan", "12.00", day: 22)
        let gym = try monthly("Gym", "30.00", day: 10)
        let ledger = try expenses([
            ("Internet", "27.90", fixture.day(2026, 9, 2)),
            ("Video streaming", "12.99", fixture.day(2026, 9, 22)),
            ("Video streaming", "12.99", fixture.day(2026, 9, 23)),
        ])
        let checks = try SubscriptionChargeChecks.evaluate(
            [internet, video, mobile, gym], ledger: ledger, today: fixture.today)
        let byName = Dictionary(uniqueKeysWithValues: checks.map { ($0.name, $0.result) })
        guard case .amountDiffers(_, let difference) = byName["Internet"] else {
            Issue.record("Internet is not amount differs")
            return
        }
        #expect(difference == (try fixture.money("3.00")))
        guard case .multiple(let found) = byName["Video streaming"] else {
            Issue.record("Video streaming is not multiple")
            return
        }
        #expect(found.map(\.date) == [try fixture.day(2026, 9, 22), try fixture.day(2026, 9, 23)])
        // A record with an active subscription link is already matched, so the other record is the only candidate.
        let link = try SubscriptionActualLink(
            metadata: RecordMetadata(spaceID: ledger.spaceID),
            subscription: .init(spaceID: ledger.spaceID, id: video.subscription.id),
            actual: .init(spaceID: ledger.spaceID, id: found[0].component), share: found[0].amount)
        let linked = try SubscriptionChargeChecks.evaluate([video], ledger: ledger, links: [link], today: fixture.today)
        guard case .matched(let only) = linked.first?.result else {
            Issue.record("Video streaming is not matched after the link")
            return
        }
        #expect(only.component == found[1].component)
        #expect(byName["Mobile plan"] == .waiting)
        #expect(byName["Gym"] == .notFound)
    }

    @Test("A no adds the yearly cost to could save and keeps the plan; a recent yes is not due")
    func usage() throws {
        let noAnswer = try monthly("Music streaming", "9.99")
        let unused = try with(
            try monthly("Video streaming", "12.99"),
            profile: SubscriptionProfile(usage: .init(inUse: false, day: fixture.today)))
        let recent = try with(
            try monthly("Cloud storage", "2.99"),
            profile: SubscriptionProfile(usage: .init(inUse: true, day: try fixture.today.adding(days: -72))))
        let old = try with(
            try monthly("Mobile plan", "12.00"),
            profile: SubscriptionProfile(usage: .init(inUse: true, day: try fixture.today.adding(days: -91))))
        let plans = [noAnswer, unused, recent, old]
        #expect(
            SubscriptionPortfolio.dueForUsageReview(plans, today: fixture.today).map(\.subscription.name) == [
                "Mobile plan", "Music streaming",
            ])
        let save = try SubscriptionPortfolio.couldSave(plans, today: fixture.today)
        #expect(save.map(\.yearly) == [try fixture.money("155.88")])
        #expect(unused.subscription.metadata.state.isActive)
    }

    @Test("Two video services overlap; two insurances do not; exposure keeps each currency apart")
    func overlapAndExposure() throws {
        let video = try with(try monthly("Video A", "12.99"), profile: SubscriptionProfile(kind: .video))
        let other = try with(try monthly("Video B", "9.99"), profile: SubscriptionProfile(kind: .video))
        let first = try with(try monthly("Home insurance", "20.00"), profile: SubscriptionProfile(kind: .insurance))
        let second = try with(try monthly("Car insurance", "40.00"), profile: SubscriptionProfile(kind: .insurance))
        let gel = try monthly("Transit", "30.00", currency: Currency(code: "GEL"))
        let overlaps = try SubscriptionPortfolio.overlaps([video, other, first, second, gel], today: fixture.today)
        #expect(overlaps.map(\.kind) == [.video])
        #expect(overlaps.first?.lines.map(\.monthly) == [try fixture.money("12.99"), try fixture.money("9.99")])
        let exposure = try SubscriptionPortfolio.exposure([video, gel], accounts: [], today: fixture.today)
        #expect(exposure.count == 1)
        let gelTotal = try Money("30.00", currency: Currency(code: "GEL"))
        #expect(exposure.first?.monthlyTotals == [try fixture.money("12.99"), gelTotal])
    }

    // MARK: - Helpers

    func with(
        _ plan: SubscriptionPlan, profile: SubscriptionProfile? = nil, access: [ServiceInterval]? = nil
    ) throws -> SubscriptionPlan {
        let owner = plan.subscription
        let subscription = try Subscription(
            id: owner.id, metadata: owner.metadata, name: owner.name, recurrence: owner.recurrence,
            counterparty: owner.counterparty, profile: profile ?? owner.profile)
        return try SubscriptionPlan(
            subscription: subscription, rule: plan.rule, recurrences: plan.recurrences, terms: plan.terms,
            access: access ?? plan.access, reportingCurrency: plan.reportingCurrency, horizon: plan.horizon)
    }

    /// One EUR account with an expense for each row; the payee is a counterparty named as given.
    func expenses(_ rows: [(String, String, FinancialDate)]) throws -> LedgerBook {
        let space = fixture.space
        let metadata = fixture.metadata
        let account = try Account(metadata: metadata, name: "Everyday", type: .bank)
        let unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: fixture.money("1000"), date: fixture.day(2026, 8, 1))
        var payees: [String: Counterparty] = [:]
        for name in Set(rows.map(\.0)) { payees[name] = try Counterparty(metadata: metadata, name: name) }
        var operations: [LedgerCommandOperation] = [.account(account), .unit(unit), .opening(opening)]
        operations += payees.values.map { .counterparty($0) }
        for (name, amount, date) in rows {
            let money = try fixture.money(amount)
            let component = try EventComponent(
                metadata: metadata, purpose: .expense, amount: money,
                counterparty: payees[name].map { .init(spaceID: space, id: $0.id) })
            let movement = try AccountMovement(
                metadata: metadata, component: .init(spaceID: space, id: component.id), unit: unit,
                amount: money.negated())
            operations.append(
                .event(
                    try LedgerEvent(
                        metadata: metadata, dates: .init(financialDate: date, recordedAt: metadata.createdAt),
                        content: .init(components: [component], movements: [movement]))))
        }
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "expenses"), operations: operations, authorDeviceID: UUID())
        return try LedgerBook(spaceID: space).applying(command, at: metadata.createdAt).book
    }
}
