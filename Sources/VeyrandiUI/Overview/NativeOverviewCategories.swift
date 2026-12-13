#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewCategories: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let snapshot: NativeOverviewSnapshot
        let weekly: Bool
        var fullList = false
        @Environment(NativeLedgerSession.self) private var ledger
        @Figures private var figures
        private var categories: [NativeOverviewCategory] {
            weekly ? snapshot.week.categories : snapshot.categories
        }

        private var life: [EntityID<VeyrandiCore.Category>?: ExactRational]? {
            guard figures.showsTime else { return nil }
            guard weekly else {
                return figures.measure { NativeOverviewReadoutTime(snapshot, basis: $0) }?.categories() ?? [:]
            }
            return figures.measure { $0.expense(snapshot.week.life) }?.categories ?? [:]
        }

        private var scope: OverviewRoute.Scope { weekly ? .week : .month }

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                if !fullList {
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .categories(scope))) {
                        OverviewSectionTitle(key: "Categories")
                    }
                }
                NativeOverviewCategoryBreakdown(
                    categories: categories, fullList: fullList, life: life, figures: figures
                ) { category in
                    ledger.spaceID.overviewRoute(
                        in: routeRoot, .categoryRecords(OverviewRouteResolution.selector(for: category, scope: scope)))
                }
            }
        }
    }
#endif
