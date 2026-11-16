#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// The categories of the selected day, in the order and colors of the split column.
    struct NativeOverviewDayLegend: View {
        let categories: [NativeOverviewCategory]
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        var body: some View {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(categories.enumerated()), id: \.offset) { _, category in
                    if textSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 2) {
                            name(category)
                            amount(category)
                        }
                        .accessibilityElement(children: .combine)
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            name(category)
                            Spacer(minLength: 4)
                            amount(category)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .font(.subheadline)
        }

        private func name(_ category: NativeOverviewCategory) -> some View {
            HStack(spacing: 8) {
                // The swatch is a short capsule, the shape of the column part.
                Capsule().fill(OverviewColors.category(category)).frame(width: 6, height: 14)
                    .accessibilityHidden(true)
                Text(verbatim: category.name ?? Localizer(locale: locale)("Uncategorized"))
                    .foregroundStyle(Color.primary)
            }
        }

        private func amount(_ category: NativeOverviewCategory) -> some View {
            OverviewAmount(
                money: category.complete ? OverviewPresentation.money(category.amount) : nil,
                estimated: category.isEstimated
            )
        }
    }
#endif
