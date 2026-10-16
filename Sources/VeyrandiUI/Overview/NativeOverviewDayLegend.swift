#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeOverviewDayLegend: View {
        let categories: [NativeOverviewCategory]
        @Environment(\.locale) private var locale
        var body: some View {
            LazyVStack(alignment: .leading, spacing: 8) {
                ForEach(Array(categories.enumerated()), id: \.offset) { _, category in
                    HStack {
                        Circle().fill(OverviewColors.category(category)).frame(width: 8, height: 8)
                            .accessibilityHidden(true)
                        Text(verbatim: category.name ?? Localizer(locale: locale)("Uncategorized"))
                        Spacer(minLength: 4)
                        OverviewAmount(
                            money: category.complete ? OverviewPresentation.money(category.amount) : nil,
                            estimated: category.isEstimated)
                    }
                }
            }
            .font(.caption)
        }
    }
#endif
