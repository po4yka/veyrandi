#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeOverviewFlowSourceRow: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let category: NativeOverviewCategory
        var time: (shown: String, spoken: String)?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            NavigationLink(
                value: ledger.spaceID.overviewRoute(
                    in: routeRoot,
                    .categoryRecords(OverviewRouteResolution.selector(for: category, scope: .month)))
            ) {
                HStack {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Category")
                            : category.name ?? Localizer(locale: locale)(category.isOther ? "Other" : "Uncategorized")
                    )
                    Spacer(minLength: 4)
                    OverviewAmount(
                        money: category.complete ? OverviewPresentation.money(category.amount) : nil,
                        estimated: category.isEstimated, time: time)
                }
            }
        }
    }
#endif
