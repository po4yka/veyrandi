import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeLongevityOverviewTests {
    private let defaults = NativeOverviewState.defaultBlocks

    private func kinds(_ blocks: [DashboardBlock]?) -> [String] {
        (blocks ?? []).map { String(describing: $0.kind) + ($0.hidden ? ":hidden" : "") }
    }

    @Test func firstEstimateAddsTheBlockAfterTheLeadAndItsTiles() {
        let added = NativeLongevityOverview.withFirstEstimate(defaults, available: true, offered: false)
        #expect(
            kinds(added) == [
                "cashFlow", "week", "topSpending", "netWorth", "liabilities", "assets", "goals", "dayCount",
                "accounts", "upcomingPayments", "categories", "context", "insights",
            ])
    }

    @Test func blockIsNotAddedAgainAfterItWasOffered() {
        let hidden = defaults + [DashboardBlock(kind: .dayCount, hidden: true)]
        #expect(NativeLongevityOverview.withFirstEstimate(hidden, available: true, offered: true) == nil)
        #expect(NativeLongevityOverview.withFirstEstimate(defaults, available: true, offered: true) == nil)
    }

    @Test func hiddenBlockStaysHiddenWhenTheProfileChanges() {
        let hidden = defaults + [DashboardBlock(kind: .dayCount, hidden: true)]
        #expect(NativeLongevityOverview.withFirstEstimate(hidden, available: true, offered: false) == nil)
        #expect(
            NativeLongevityOverview.shown(hidden, available: true).last == DashboardBlock(kind: .dayCount, hidden: true)
        )
    }

    @Test func noEstimateAddsNoBlockAndShowsNone() {
        #expect(NativeLongevityOverview.withFirstEstimate(defaults, available: false, offered: false) == nil)
        let stored = defaults + [DashboardBlock(kind: .dayCount)]
        #expect(kinds(NativeLongevityOverview.shown(stored, available: false)) == kinds(defaults))
        #expect(NativeLongevityOverview.shown(stored, available: true) == stored)
    }

    @Test func blockIsOfferedForAdditionOnlyWithAnEstimate() {
        let all = DashboardBlockKind.allCases
        #expect(!NativeLongevityOverview.addable(all, available: false).contains(.dayCount))
        #expect(NativeLongevityOverview.addable(all, available: true).contains(.dayCount))
        #expect(NativeLongevityOverview.addable(all, available: false).count == all.count - 1)
    }

    @Test func emptyLayoutGetsTheBlock() {
        #expect(kinds(NativeLongevityOverview.withFirstEstimate([], available: true, offered: false)) == ["dayCount"])
    }

    @Test func dayCountIsNotInTheInitialArrangement() {
        #expect(!defaults.contains { $0.kind == .dayCount })
    }
}
