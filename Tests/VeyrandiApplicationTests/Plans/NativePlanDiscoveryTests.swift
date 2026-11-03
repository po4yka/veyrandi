import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePlanDiscoveryTests {
    static let instant = Date(timeIntervalSince1970: 1_792_000_000)
    static let english = Locale(identifier: "en_US")
    static let russian = Locale(identifier: "ru_RU")

    static func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    static func plan(
        _ name: String, kind: PlanKind = .purchase, status: NativePlanStatus = .active, archived: Bool = false,
        target: FinancialDate? = nil, estimate: Money? = nil, category: EntityID<VeyrandiCore.Category>? = nil,
        note: String? = nil
    ) throws -> NativePlan {
        NativePlan(
            name: name, kind: kind, status: status, archived: archived, targetDate: target, estimate: estimate,
            category: category, note: note,
            wishlist: kind == .purchase ? .wanted : nil, createdAt: instant, updatedAt: instant)
    }

    static func eur(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    static func names(
        _ book: NativeLifeBook, view: NativePlanDiscovery.View = .all, search: String = "",
        filters: NativePlanDiscovery.Filters = .init(), locale: Locale = english
    ) -> [String] {
        NativePlanDiscovery.plans(book, view: view, search: search, filters: filters, locale: locale).map(\.name)
    }

    @Test func viewsSplitPurchasesFromEveryOtherKind() throws {
        let book = NativeLifeBook(plans: [
            try Self.plan("Camera bag"), try Self.plan("Move flat", kind: .relocation),
            try Self.plan("Birthday", kind: .event), try Self.plan("Roof", kind: .repair),
        ])
        #expect(Self.names(book) == ["Birthday", "Camera bag", "Move flat", "Roof"])
        #expect(Self.names(book, view: .purchases) == ["Camera bag"])
        #expect(Self.names(book, view: .expenses) == ["Birthday", "Move flat", "Roof"])
    }

    @Test(arguments: [
        ("CAMERA", "Camera bag", english),
        ("ёлка", "Новогодняя ЁЛКА", russian),
        ("café", "Weekend in a CAFÉ", english),
        ("cafe\u{0301}", "Café crème", english),
        ("ＲＡＩＬ", "Rail pass", english),
        ("synthetic", "Lens", english),
    ])
    func searchFoldsCaseAndCompatibilityForms(query: String, name: String, locale: Locale) throws {
        let book = NativeLifeBook(plans: [
            try Self.plan(name, note: name == "Lens" ? "Synthetic note" : nil), try Self.plan("Unrelated"),
        ])
        #expect(Self.names(book, search: query, locale: locale) == [name])
    }

    @Test func searchKeepsAccentsDistinctAndBlankSearchMatchesAll() throws {
        let book = NativeLifeBook(plans: [try Self.plan("Café"), try Self.plan("Cafe")])
        #expect(Self.names(book, search: "Café") == ["Café"])
        #expect(Self.names(book, search: "   ") == ["Cafe", "Café"])
    }

    @Test func eachFilterNarrowsTheResult() throws {
        let groceries = EntityID<VeyrandiCore.Category>()
        let book = NativeLifeBook(plans: [
            try Self.plan("Camera bag", target: Self.day(10, 12), category: groceries),
            try Self.plan("Move flat", kind: .relocation, status: .onHold, target: Self.day(11, 2)),
            try Self.plan("Draft idea", status: .draft),
            try Self.plan("Done trip", kind: .event, status: .completed, target: Self.day(9, 1)),
        ])
        #expect(Self.names(book, filters: .init(kinds: [.relocation])) == ["Move flat"])
        #expect(Self.names(book, filters: .init(statuses: [.draft, .completed])) == ["Done trip", "Draft idea"])
        #expect(Self.names(book, filters: .init(category: groceries)) == ["Camera bag"])
        #expect(Self.names(book, filters: .init(from: try Self.day(10, 1))) == ["Camera bag", "Move flat"])
        #expect(Self.names(book, filters: .init(through: try Self.day(10, 31))) == ["Done trip", "Camera bag"])
        let october = NativePlanDiscovery.Filters(from: try Self.day(10, 1), through: try Self.day(10, 31))
        #expect(Self.names(book, filters: october) == ["Camera bag"])
        #expect(Self.names(book, search: "Rail", filters: october).isEmpty)
    }

    @Test func anEndBeforeTheStartIsRefusedAndMatchesNothing() throws {
        let filters = NativePlanDiscovery.Filters(from: try Self.day(10, 31), through: try Self.day(10, 1))
        #expect(throws: NativePlanDiscoveryError.endBeforeStart) { try filters.validate() }
        let book = NativeLifeBook(plans: [try Self.plan("Camera bag", target: Self.day(10, 12))])
        #expect(Self.names(book, filters: filters).isEmpty)
        try NativePlanDiscovery.Filters(from: try Self.day(10, 1), through: try Self.day(10, 1)).validate()
    }

    @Test func archiveVisibilityIsIndependentOfStatus() throws {
        let book = NativeLifeBook(plans: [
            try Self.plan("Current"), try Self.plan("Old", archived: true),
        ])
        #expect(Self.names(book) == ["Current"])
        #expect(Self.names(book, filters: .init(archive: .includeArchived)) == ["Current", "Old"])
        #expect(Self.names(book, filters: .init(archive: .archivedOnly)) == ["Old"])
    }

    @Test func cancelledPlansAreHiddenUntilAskedForAndThenSortLast() throws {
        let book = NativeLifeBook(plans: [
            try Self.plan("Zebra", target: Self.day(12, 1)), try Self.plan("Apple"),
            try Self.plan("Ant", status: .cancelled, target: Self.day(1, 1)),
            try Self.plan("Mango", target: Self.day(11, 1)), try Self.plan("Banana", target: Self.day(11, 1)),
        ])
        #expect(Self.names(book) == ["Banana", "Mango", "Zebra", "Apple"])
        #expect(Self.names(book, filters: .init(showCancelled: true)) == ["Banana", "Mango", "Zebra", "Apple", "Ant"])
        #expect(Self.names(book, filters: .init(statuses: [.cancelled])) == ["Ant"])
    }

    @Test func summaryCountsActiveAndOnHoldAndSumsOneCurrencyExactly() throws {
        let plans = [
            try Self.plan("A", estimate: Self.eur("10.10")),
            try Self.plan("B", status: .onHold, estimate: Self.eur("0.25")),
            try Self.plan("Draft", status: .draft, estimate: Self.eur("99.00")),
            try Self.plan("Done", status: .completed, estimate: Self.eur("5.00")),
        ]
        let summary = NativePlanDiscovery.summary(plans, reporting: .eur)
        #expect(summary == .init(count: 2, estimated: try Money("10.35", currency: .eur), partial: false))
        let missing = NativePlanDiscovery.summary(plans + [try Self.plan("No price")], reporting: .eur)
        #expect(missing == .init(count: 3, estimated: try Money("10.35", currency: .eur), partial: true))
    }

    @Test func summaryOfMixedCurrenciesHasNoTotalAndIsPartial() throws {
        let plans = [
            try Self.plan("A", estimate: Self.eur("10.00")),
            try Self.plan("B", estimate: Money("5.00", currency: .usd)),
        ]
        #expect(NativePlanDiscovery.summary(plans, reporting: .eur) == .init(count: 2, estimated: nil, partial: true))
    }

    @Test func summaryWithoutEstimatesUsesTheReportingCurrency() throws {
        let plans = [try Self.plan("A")]
        #expect(
            NativePlanDiscovery.summary(plans, reporting: .eur)
                == .init(count: 1, estimated: try Money("0", currency: .eur), partial: true))
        #expect(NativePlanDiscovery.summary([], reporting: nil) == .init(count: 0, estimated: nil, partial: false))
    }
}

struct NativeWishlistTests {
    static func today() throws -> FinancialDate { try FinancialDate(year: 2026, month: 12, day: 31) }

    @Test func aFutureDatedExpenseIsNotAConfirmedPurchaseYet() throws {
        let fixture = try NativePurchaseFixture()
        let (ledger, events) = try fixture.book([
            .init(amount: "40.00", day: try fixture.day(10, 2)),
            .init(amount: "60.00", day: try fixture.day(10, 9)),
        ])
        let plan = try NativePlanDiscoveryTests.plan("Camera bag")
        var book = NativeLifeBook(plans: [plan])
        let today = try fixture.day(10, 8)
        let candidates = NativeWishlist.candidates(for: plan.id, in: book, read: ledger, today: today)
        #expect(candidates.map(\.event) == [events[0]])
        #expect(throws: NativeWishlistError.needsConfirmedPurchase) {
            try NativeWishlist.set(
                .bought(event: events[1]), plan: plan.id, in: &book, read: ledger, at: (today, Date()))
        }
        #expect(NativeWishlist.confirmed(events[1], read: ledger, today: today) == nil)
        #expect(NativeWishlist.confirmed(events[1], read: ledger, today: try fixture.day(10, 9)) != nil)
    }
    @Test func boughtNeedsAnEffectiveExpenseOfTheCurrentSpace() throws {
        let fixture = try NativePurchaseFixture()
        let (ledger, events) = try fixture.book([
            .init(amount: "40.00", day: try fixture.day(10, 2)),
            .init(amount: "900.00", day: try fixture.day(10, 3), purpose: .income),
        ])
        let plan = try NativePlanDiscoveryTests.plan("Camera bag")
        var book = NativeLifeBook(plans: [plan])
        let later = NativePlanDiscoveryTests.instant.addingTimeInterval(60)

        #expect(throws: NativeWishlistError.needsConfirmedPurchase) {
            try NativeWishlist.set(
                .bought(event: .init()), plan: plan.id, in: &book, read: ledger, at: (try Self.today(), later))
        }
        #expect(throws: NativeWishlistError.needsConfirmedPurchase) {
            try NativeWishlist.set(
                .bought(event: events[1]), plan: plan.id, in: &book, read: ledger, at: (try Self.today(), later))
        }
        #expect(book.plans[0].wishlist == .wanted)

        try NativeWishlist.set(
            .bought(event: events[0]), plan: plan.id, in: &book, read: ledger, at: (try Self.today(), later))
        #expect(book.plans[0].wishlist == .bought(event: events[0]))
        #expect(book.plans[0].updatedAt == later)
        try book.validate()

        try NativeWishlist.set(.postponed, plan: plan.id, in: &book, read: ledger, at: (try Self.today(), later))
        #expect(book.plans[0].wishlist == .postponed)
    }

    @Test func aRecordOfAnotherSpaceOrInTrashIsNotConfirmed() throws {
        let fixture = try NativePurchaseFixture()
        let other = try NativePurchaseFixture()
        let (ledger, events) = try fixture.book([.init(amount: "40.00", day: try fixture.day(10, 2))])
        let (foreign, _) = try other.book([])
        let plan = try NativePlanDiscoveryTests.plan("Camera bag")
        var book = NativeLifeBook(plans: [plan])
        #expect(throws: NativeWishlistError.needsConfirmedPurchase) {
            try NativeWishlist.set(
                .bought(event: events[0]), plan: plan.id, in: &book, read: foreign, at: (try Self.today(), Date()))
        }
        let identity = try CommandIdentity(
            payloadDigest: "trash",
            expectedRevisions: [
                .init(target: .event(.init(spaceID: fixture.space, id: events[0])), revision: .initial)
            ])
        let trashed = try ledger.applying(
            fixture.entry.command("trash", [.trashEvents([events[0]])], identity: identity),
            at: fixture.entry.instant.addingTimeInterval(60)
        ).book
        #expect(throws: NativeWishlistError.needsConfirmedPurchase) {
            try NativeWishlist.set(
                .bought(event: events[0]), plan: plan.id, in: &book, read: trashed, at: (try Self.today(), Date()))
        }
    }

    @Test func onlyAPurchasePlanHasAWishlist() throws {
        let fixture = try NativePurchaseFixture()
        let (ledger, _) = try fixture.book([])
        let plan = try NativePlanDiscoveryTests.plan("Move flat", kind: .relocation)
        var book = NativeLifeBook(plans: [plan])
        #expect(throws: NativeWishlistError.notAPurchasePlan) {
            try NativeWishlist.set(.wanted, plan: plan.id, in: &book, read: ledger, at: (try Self.today(), Date()))
        }
    }

    @Test func candidatesAreRecentExpensesNotLinkedToAnotherPlan() throws {
        let fixture = try NativePurchaseFixture()
        let (ledger, events) = try fixture.book([
            .init(amount: "40.00", day: try fixture.day(10, 2), payee: fixture.store),
            .init(amount: "12.00", day: try fixture.day(10, 5)),
            .init(amount: "900.00", day: try fixture.day(10, 6), purpose: .income),
        ])
        var linked = try NativePlanDiscoveryTests.plan("Linked")
        linked.wishlist = .bought(event: events[1])
        let open = try NativePlanDiscoveryTests.plan("Open")
        let book = NativeLifeBook(plans: [linked, open])
        let candidates = NativeWishlist.candidates(for: open.id, in: book, read: ledger, today: try Self.today())
        #expect(candidates.map(\.event) == [events[0]])
        #expect(candidates.first?.payee == "Store")
        #expect(candidates.first?.amount == (try Money("40.00", currency: .eur)))
        let own = NativeWishlist.candidates(for: linked.id, in: book, read: ledger, today: try Self.today())
        #expect(own.map(\.event) == [events[1], events[0]])
    }
}
