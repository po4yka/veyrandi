import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

struct NativeOverviewContentAvailabilityTests {
    private let fixture: NativeEntryFixture
    private let overflow = String(repeating: "9", count: 38)

    init() throws { fixture = try NativeEntryFixture() }

    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

    private func rational(_ text: String) throws -> ExactRational { ExactRational(try ExactDecimal(text)) }

    @Test func rationalCompanionsReturnTheValueOrNilWhenTheDivisorIsZero() throws {
        let half = try rational("0.5")
        #expect(try half.quantizedIfRepresentable(scale: 2)?.value == ExactDecimal("0.5"))
        #expect(try half.percentIfRepresentable(scale: 0)?.value == ExactDecimal("50"))
        #expect(try rational("6").dividedIfAvailable(by: rational("3")) == rational("2"))
        #expect(try rational("6").dividedIfAvailable(by: .zero) == nil)
        #expect(try rational("1").comparedIfAvailable(to: rational("2")) == .orderedAscending)
    }

    @Test func shareIsTheQuotientOrNilForAZeroWhole() throws {
        let part = try ExactDecimal("1")
        #expect(try part.shareIfAvailable(of: ExactDecimal("4"), scale: 2) == ExactDecimal("0.25"))
        #expect(part.shareIfAvailable(of: .zero, scale: 2) == nil)
    }

    private func trip(extras: NativeTripExtras = .none, budget: String = "500") throws -> NativeOverviewTrip {
        try NativeOverviewTrip(
            definition: .init(
                name: "Synthetic trip", kind: .trip, dates: .init(start: fixture.day, end: fixture.day),
                budget: eur(budget)),
            extras: extras)
    }

    @Test func aTripTogglesItsClosedStateAndReplacesItsExtras() throws {
        let open = try trip()
        let closed = try #require(open.togglingClosedIfAvailable())
        #expect(closed.isClosed)
        #expect(closed.togglingClosedIfAvailable()?.isClosed == false)
        let extras = NativeTripExtras(travelCurrency: .usd)
        #expect(open.replacingExtrasIfAvailable(extras)?.extras.travelCurrency == .usd)
        let dollars = try NativeTripCategoryBudget(category: .init(), planned: Money("5", currency: .usd))
        #expect(open.replacingExtrasIfAvailable(.init(categoryPlan: [dollars])) == nil)
    }

    @Test func sharingAndMemberRemovalReturnTheValueOrNil() throws {
        let sharing = try #require(
            NativeTripSharing.ifValid(members: ["You", "Ana", "Giorgi"], payers: [:], settlements: []))
        #expect(sharing.members == ["You", "Ana", "Giorgi"])
        #expect(NativeTripSharing.ifValid(members: ["Ana", "ana"], payers: [:], settlements: []) == nil)
        let reduced = try #require(sharing.removingMembersIfAvailable(at: IndexSet(integer: 2)))
        #expect(reduced.members == ["You", "Ana"])
        #expect(sharing.removingMembersIfAvailable(at: IndexSet(integer: 0)) == nil)
    }

    @Test func aCategoryBudgetIsValidOnlyWithANonNegativePlan() throws {
        let category = EntityID<VeyrandiCore.Category>()
        let valid = try #require(NativeTripCategoryBudget.ifValid(category: category, planned: eur("40")))
        #expect(valid.planned == (try eur("40")))
        #expect(NativeTripCategoryBudget.ifValid(category: category, planned: try eur("-1")) == nil)
    }

    private func settled(_ amount: String) throws -> NativeTripSharing {
        let money = try eur(amount)
        let transfers = try [
            NativeTripTransfer(from: 0, recipient: 1, amount: money),
            NativeTripTransfer(from: 0, recipient: 1, amount: money),
        ]
        return try NativeTripSharing(
            members: ["You", "Ana"], settlements: [.init(day: fixture.day, transfers: transfers)])
    }

    @Test func balancesListTheCurrenciesOrAreNilWhenSettlementsOverflow() throws {
        let book = try LedgerBook(spaceID: fixture.space)
        let small = try trip(extras: .init(sharing: settled("10")))
        let rows = try #require(NativeTripBalance.balancesIfAvailable(small, ledger: book, today: fixture.day))
        #expect(rows.map(\.currency) == [.eur])
        let large = try trip(extras: .init(sharing: settled(overflow)))
        #expect(NativeTripBalance.balancesIfAvailable(large, ledger: book, today: fixture.day) == nil)
    }

    private func overflowPlan() throws -> NativeTripExtras {
        let plan = try [
            NativeTripCategoryBudget(category: .init(), planned: eur(overflow)),
            NativeTripCategoryBudget(category: .init(), planned: eur(overflow)),
        ]
        return .init(categoryPlan: plan)
    }

    @Test func categorySpendingListsThePlanOrIsNilWhenThePlanOverflows() throws {
        let read = try fixture.read(LedgerBook(spaceID: fixture.space))
        let category = EntityID<VeyrandiCore.Category>()
        let plan = try NativeTripCategoryBudget(category: category, planned: eur("40"))
        let ready = try trip(extras: .init(categoryPlan: [plan]))
        let spending = try #require(
            NativeTripCategorySpending.readIfAvailable(trip: ready, read: read, today: fixture.day, rates: []))
        #expect(spending.rows.map(\.category) == [category])
        #expect(spending.planned == (try eur("40")))
        let broken = try trip(extras: overflowPlan())
        #expect(
            NativeTripCategorySpending.readIfAvailable(trip: broken, read: read, today: fixture.day, rates: []) == nil)
    }

    @Test func tripProjectionSumsTheLinkedSpending() throws {
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let linked = try fixture.transfer()
        let withTransfer = try book.applying(fixture.command("t", [.event(linked)]), at: fixture.instant).book
        let ready = try NativeOverviewTrip(
            definition: trip().definition, linkedEventIDs: [linked.id.rawValue])
        let projection = try #require(
            NativeOverviewTripProjection.calculateIfAvailable(
                trip: ready, read: fixture.read(withTransfer), today: fixture.day, rates: []))
        #expect(projection.spent?.money == (try eur("2")))
    }

    @Test func workComparisonCalculatesTheWorkHours() throws {
        let read = try fixture.read(LedgerBook(spaceID: fixture.space))
        let inputs = try NativeOverviewWorkInsight(
            cost: .price(name: "Synthetic laptop", amount: eur("100")),
            earnings: .entered(netPay: eur("1000"), paidHours: ExactDecimal("160")),
            period: .init(start: fixture.day, end: fixture.day))
        let outcome = try #require(
            NativeWorkComparison.resolveIfAvailable(inputs, jobs: [], plans: [], book: nil, read: read))
        let result = try #require(try outcome.get().calculateIfAvailable(read: read, cutoff: fixture.day, rates: []))
        #expect(result.workHours == ExactRational(ExactDecimal(integer: 16)))
    }

    private func job(rate: String) throws -> NativeJob {
        let day = fixture.day
        let terms = try NativeJobTerms(
            starts: day,
            definition: .init(
                basis: .hourly(eur(rate)),
                adjustments: .init(overtimeMultiplier: ExactDecimal("1.5"), userDeductionRate: ExactDecimal("0.1"))))
        var result = NativeJob(name: "Cafe", currency: .eur, terms: [terms], createdAt: fixture.instant)
        let start = fixture.instant
        result.shifts = [
            .init(
                details: .init(
                    day: day, startedAt: start, endedAt: start.addingTimeInterval(8 * 3600),
                    overtimeSeconds: .zero))
        ]
        return result
    }

    @Test func workComparisonReturnsTheBasisOrNilWhenThePayOverflows() throws {
        let read = try fixture.read(LedgerBook(spaceID: fixture.space))
        func outcome(_ rate: String) throws -> Result<NativeWorkResolved, NativeWorkGap>? {
            let paid = try job(rate: rate)
            let inputs = try NativeOverviewWorkInsight(
                cost: .price(name: "Synthetic laptop", amount: eur("36")),
                earnings: .jobs([paid.id], pay: .net, hours: .shifts),
                period: .init(start: fixture.day, end: fixture.day))
            return NativeWorkComparison.resolveIfAvailable(inputs, jobs: [paid], plans: [], book: nil, read: read)
        }
        let paid = try #require(try outcome("10")).get()
        #expect(paid.bases.map(\.earnings) == [try eur("72")])
        #expect(paid.paidHours == ExactRational(ExactDecimal(integer: 8)))
        #expect(try outcome(overflow) == nil)
    }
}
