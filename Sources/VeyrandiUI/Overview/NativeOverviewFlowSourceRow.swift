#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeOverviewFlowSourceRow: View {
        let category: NativeOverviewCategory
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            NavigationLink {
                NativeOverviewSourceRecords(eventIDs: Set(category.eventIDs), title: "Category")
            } label: {
                HStack {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Category")
                            : category.name ?? Localizer(locale: locale)(category.isOther ? "Other" : "Uncategorized")
                    )
                    Spacer(minLength: 4)
                    OverviewAmount(
                        money: category.complete ? OverviewPresentation.money(category.amount) : nil,
                        estimated: category.isEstimated)
                }
            }
        }
    }
#endif
