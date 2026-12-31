#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct OverviewRouteView: View {
        let spaceID: UUID
        let route: OverviewRoute
        @Environment(\.nativeOverviewSnapshotSession) private var snapshots
        @Environment(NativeLedgerSession.self) private var ledger

        private struct Freshness: Hashable {
            let read: CalculationReadBasis?
            let shown: CalculationReadBasis?
        }

        var body: some View {
            page.task(id: Freshness(read: ledger.financialRead?.basis, shown: snapshots?.snapshot?.basis)) {
                await refresh()
            }
        }

        private func refresh() async {
            guard let shown = snapshots?.snapshot, let read = ledger.financialRead, read.basis != shown.basis else {
                return
            }
            do {
                let result = try await offMainActor {
                    try NativeOverviewProjection.calculate(read: read, query: shown.query)
                }
                try Task.checkCancellation()
                guard ledger.financialRead?.basis == result.basis else { return }
                snapshots?.publish(result)
            } catch {
                NativeFailureLog.record("overview page refresh", error)
            }
        }

        @ViewBuilder private var page: some View {
            switch route {
            case .trips: NativeOverviewTripsList()
            case let .trip(tripID): NativeOverviewTripDetail(tripID: tripID)
            case .workInsight: NativeOverviewWorkInsightDetail().nativeOpensInsight(.work, spaceID: spaceID)
            case let .emptyOwner(kind): NativeOverviewEmptyOwner(kind: kind)
            case .cashFlowDetail: calculated { NativeOverviewCashFlowDetail(snapshot: $0) }
            case .flowList: calculated { NativeOverviewCashFlowList(snapshot: $0) }
            case let .days(scope): calculated { NativeOverviewDaysList(snapshot: $0, weekly: scope == .week) }
            case let .dayRecords(day):
                calculated { records(OverviewRouteResolution.day(day, in: $0), title: "Operations") }
            case .periodRecords:
                calculated { records(OverviewRouteResolution.period(in: $0), title: "Operations") }
            case let .flowRecords(kind):
                calculated {
                    records(OverviewRouteResolution.flow(kind, in: $0), title: kind == .income ? "Income" : "Spent")
                }
            case let .categoryRecords(selector):
                calculated { category(selector, in: $0) }
            case let .categories(scope): calculated { categories($0, scope: scope) }
            case .upcoming: calculated { NativeOverviewUpcomingList(snapshot: $0) }
            case .capitalHistory: calculated { NativeOverviewCapitalHistory(snapshot: $0) }
            case let .capitalSnapshot(day): calculated { snapshotDetail(day, in: $0) }
            case let .positions(liabilities):
                calculated { NativeOverviewPositions(snapshot: $0, liabilities: liabilities) }
            case .unavailableValues: calculated { NativeOverviewUnavailableValues(snapshot: $0) }
            case .monthChange:
                calculated { snapshot in
                    if let month = snapshot.month {
                        NativeOverviewMonthChangePage(month: month)
                    } else {
                        NativeOverviewRouteUnavailable()
                    }
                }
            case let .monthChangeRecords(categoryID):
                calculated { snapshot in
                    if let month = snapshot.month,
                        let category = OverviewRouteResolution.monthChange(categoryID, in: month)
                    {
                        NativeOverviewMonthChangeRecords(month: month, category: category)
                    } else {
                        NativeOverviewRouteUnavailable()
                    }
                }
            }
        }

        @ViewBuilder private func calculated<Page: View>(
            @ViewBuilder _ page: (NativeOverviewSnapshot) -> Page
        ) -> some View {
            if let snapshot = snapshots?.snapshot {
                page(snapshot)
            } else {
                NativeOverviewRouteUnavailable()
            }
        }

        @ViewBuilder private func records(
            _ eventIDs: Set<EntityID<LedgerEvent>>?, title: String
        ) -> some View {
            if let eventIDs {
                NativeOverviewSourceRecords(eventIDs: eventIDs, title: title)
            } else {
                NativeOverviewRouteUnavailable()
            }
        }

        @ViewBuilder private func category(
            _ selector: OverviewRoute.CategorySelector, in snapshot: NativeOverviewSnapshot
        ) -> some View {
            let category = OverviewRouteResolution.category(selector, in: snapshot)
            let input = categoryInput(selector.scope, in: snapshot)
            if let category, !category.isOther, let input {
                NativeCategoryPage(category: category, input: input.value, covered: input.covered)
            } else if let category {
                NativeOverviewSourceRecords(
                    eventIDs: Set(category.eventIDs), title: category.isOther ? "Other" : "Category",
                    total: input.map {
                        .init(
                            period: $0.covered, total: category.complete ? category.amount : nil,
                            estimated: category.isEstimated)
                    })
            } else {
                NativeOverviewRouteUnavailable()
            }
        }

        private func categoryInput(
            _ scope: OverviewRoute.Scope, in snapshot: NativeOverviewSnapshot
        ) -> (value: NativeAnalyticsInput, covered: FinancialDateRange)? {
            guard let read = ledger.financialRead else { return nil }
            let query = snapshot.query
            let period = scope == .week ? snapshot.week.period : query.period
            do {
                let input = try NativeAnalyticsInput(
                    read: read, query: query, range: scope == .week ? .week : .month, period: period)
                let covered = try FinancialDateRange(
                    start: period.start, end: max(min(period.end, query.today), period.start))
                return (input, covered)
            } catch {
                NativeFailureLog.record("category page input", error)
                return nil
            }
        }

        @ViewBuilder private func snapshotDetail(_ day: FinancialDate, in result: NativeOverviewSnapshot) -> some View {
            if let found = OverviewRouteResolution.capitalSnapshot(day, in: result) {
                NativeNetWorthSnapshotDetail(
                    figures: NativeNetWorthSnapshotFigures(found.point, change: found.change),
                    isCurrent: found.isCurrent)
            } else {
                NativeOverviewRouteUnavailable()
            }
        }

        private func categories(_ snapshot: NativeOverviewSnapshot, scope: OverviewRoute.Scope) -> some View {
            ScrollView {
                NativeOverviewCategories(snapshot: snapshot, weekly: scope == .week, fullList: true)
                    .lumenCard().padding(20)
            }
            .lumenPage()
            .navigationTitle(Text.shell(scope == .week ? "Top spending" : "Categories"))
            .toolbarTitleDisplayMode(.inline)
        }
    }

    struct NativeOverviewRouteUnavailable: View {
        var body: some View {
            List {
                Text.shell("This Overview page is no longer available.").lumenListRow(.only)
            }
            .toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.overview.route.unavailable")
            .lumenPage()
        }
    }

    struct NativeOverviewUnavailableValues: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let snapshot: NativeOverviewSnapshot
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var reviewRates = false

        var body: some View {
            List {
                listContent.lumenListRows()
            }
            .navigationTitle(Text.shell("Unavailable values")).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.overview.unavailable.page")
            .lumenPage()
            .sheet(isPresented: $reviewRates) { NativeOverviewCurrencySheet(addRate: false) }
        }

        @ViewBuilder private var listContent: some View {
            if !snapshot.reportGaps.isEmpty {
                Section {
                    Text.shell("Review recorded income and expenses, currency rates, and opening balances.")
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .cashFlowDetail)) {
                        Text.shell("Cash flow")
                    }
                    Button {
                        reviewRates = true
                    } label: {
                        Text.shell("Currency and rates")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
            if !snapshot.capital.missing.isEmpty {
                Section {
                    NativeCapitalMissingValues(capital: snapshot.capital, root: routeRoot).padding(.vertical, 4)
                } header: {
                    Text.shell("Net worth").foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            if let goal = snapshot.firstGoal, !goal.progress.gaps.isEmpty {
                Section {
                    Text.shell("Review the money set aside for the goal and the currency rates.")
                    NavigationLink(
                        value: ShellRoute.goal(
                            root: .overview, spaceID: ledger.spaceID.rawValue, goalID: goal.goalID.rawValue)
                    ) {
                        Text.shell("Savings goals")
                    }
                }
            }
        }
    }
#endif
