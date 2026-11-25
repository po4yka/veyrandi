#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The page of an Overview route. A page that depends on the Overview result reads the published result and
    /// resolves its subject from it. A missing result or subject shows the recovery page, never another subject.
    struct OverviewRouteView: View {
        let spaceID: UUID
        let route: OverviewRoute
        @Environment(\.nativeOverviewSnapshotSession) private var snapshots

        var body: some View {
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
                    records(OverviewRouteResolution.flow(kind, in: $0), title: kind == .income ? "Income" : "Expense")
                }
            case let .categoryRecords(selector):
                calculated {
                    records(OverviewRouteResolution.category(selector, in: $0), title: "Category", category: selector)
                }
            case let .categories(scope): calculated { categories($0, scope: scope) }
            case .upcoming: calculated { NativeOverviewUpcomingList(snapshot: $0) }
            case .capitalHistory: calculated { NativeOverviewCapitalHistory(snapshot: $0) }
            case let .capitalSnapshot(day): calculated { snapshotDetail(day, in: $0) }
            case let .positions(liabilities):
                calculated { NativeOverviewPositions(snapshot: $0, liabilities: liabilities) }
            case .unavailableValues: calculated { NativeOverviewUnavailableValues(snapshot: $0) }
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
            _ eventIDs: Set<EntityID<LedgerEvent>>?, title: String, category: OverviewRoute.CategorySelector? = nil
        ) -> some View {
            if let eventIDs {
                // The route puts the light behind the record list. A sheet also shows the list, and a sheet has no
                // light.
                NativeOverviewSourceRecords(eventIDs: eventIDs, title: title, category: category).lumenPage()
            } else {
                NativeOverviewRouteUnavailable()
            }
        }

        /// The detail of one snapshot of the Net worth history, or the recovery page when the day is gone from it.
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

    /// The recovery page of an Overview route whose result or subject is gone. The system back control remains.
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

    /// The pushed page that lists the unavailable values of the month. It owns its "Currency and rates" sheet, so
    /// resolving a value keeps the page open.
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
            if !snapshot.report.gaps.isEmpty {
                Section {
                    Text.shell("Review recorded income and expenses, currency rates, and opening balances.")
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .cashFlowDetail)) {
                        Text.shell("Cash flow")
                    }
                }
            }
            if !snapshot.capital.gaps.isEmpty {
                Section {
                    Text.shell("Review capital sources and dated values.")
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .capitalHistory)) {
                        Text.shell("Net worth")
                    }
                    NavigationLink(
                        value: ledger.spaceID.overviewRoute(in: routeRoot, .positions(liabilities: false))
                    ) {
                        Text.shell("Assets")
                    }
                    NavigationLink(
                        value: ledger.spaceID.overviewRoute(in: routeRoot, .positions(liabilities: true))
                    ) {
                        Text.shell("Liabilities")
                    }
                }
            }
            if let goal = snapshot.firstGoal, !goal.progress.gaps.isEmpty {
                Section {
                    Text.shell("Review the goal’s funding and currency rates.")
                    NavigationLink(
                        value: ShellRoute.goal(
                            root: .overview, spaceID: ledger.spaceID.rawValue, goalID: goal.goalID.rawValue)
                    ) {
                        Text.shell("Savings goals")
                    }
                }
            }
            Button {
                reviewRates = true
            } label: {
                Text.shell("Currency and rates")
            }

        }
    }
#endif
