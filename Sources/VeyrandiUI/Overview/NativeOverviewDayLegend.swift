#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewDayLegend: View {
        let categories: [NativeOverviewCategory]
        var life: [EntityID<VeyrandiCore.Category>?: ExactRational]?
        @Figures private var figures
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
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.overview.dayLegend")
        }

        private func name(_ category: NativeOverviewCategory) -> some View {
            HStack(spacing: 8) {
                Capsule().fill(OverviewColors.category(category)).frame(width: 6, height: 14)
                    .accessibilityHidden(true)
                Text(verbatim: category.name ?? Localizer(locale: locale)("Uncategorized"))
                    .foregroundStyle(Color.primary)
            }
        }

        private func amount(_ category: NativeOverviewCategory) -> some View {
            OverviewAmount(
                money: category.complete ? OverviewPresentation.money(category.amount) : nil,
                estimated: category.isEstimated,
                time: life.flatMap {
                    figures.text(NativeFigure(.hours(category.hours(in: $0, among: categories)), as: .level))
                }
            )
        }
    }
#endif
