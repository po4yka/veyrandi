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
        private var categories: [NativeOverviewCategory] {
            weekly ? snapshot.week.categories : snapshot.categories
        }

        private var scope: OverviewRoute.Scope { weekly ? .week : .month }

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                if !fullList {
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .categories(scope))) {
                        OverviewSectionTitle(key: "Categories")
                    }
                }
                NativeOverviewCategoryBreakdown(categories: categories, fullList: fullList) { category in
                    ledger.spaceID.overviewRoute(
                        in: routeRoot, .categoryRecords(OverviewRouteResolution.selector(for: category, scope: scope)))
                }
            }
        }
    }

    /// The share strip and category rows that Overview and Analytics share. The owner of the list names the route.
    struct NativeOverviewCategoryBreakdown: View {
        let categories: [NativeOverviewCategory]
        var fullList = false
        let route: (NativeOverviewCategory) -> ShellRoute
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private var visible: [NativeOverviewCategory] {
            fullList ? categories : Array(categories.prefix(4))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                if hidden {
                    RoundedRectangle(cornerRadius: 8).fill(.quaternary).frame(height: 16)
                    Text.shell("Amounts are hidden")
                } else {
                    NativeOverviewShareStrip(
                        categories: (try? NativeOverviewProjection.chartCategories(categories)) ?? []
                    )
                    Text.shell("Share of recorded expense").font(.subheadline).foregroundStyle(
                        OverviewColors.secondaryLabel)
                    if categories.isEmpty {
                        Text.shell("No spending in this period")
                    }
                    ForEach(visible, id: \.self) { category in
                        NavigationLink(value: route(category)) {
                            categoryRow(category)
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                }
            }
        }

        private func categoryRow(_ category: NativeOverviewCategory) -> some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(spacing: 12))
            return layout {
                RoundedRectangle(cornerRadius: 10).fill(OverviewColors.category(category).opacity(0.14))
                    .overlay {
                        Image("tag", bundle: .module).foregroundStyle(OverviewColors.category(category)).padding(10)
                    }
                    .frame(width: 40, height: 40).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(
                        verbatim: category.name
                            ?? Localizer(locale: locale)(category.isOther ? "Other" : "Uncategorized")
                    )
                    Text(verbatim: OverviewPresentation.percentage(category.percent, locale: locale))
                        .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                }
                Spacer()
                OverviewAmount(
                    money: category.complete ? OverviewPresentation.money(category.amount) : nil,
                    estimated: category.isEstimated)
                Image(systemName: "chevron.forward").font(.caption).foregroundStyle(.secondary)
            }
            .frame(minHeight: 56).contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
    }

    struct NativeOverviewShareStrip: View {
        let categories: [NativeOverviewCategory]
        var body: some View {
            GeometryReader { geometry in
                HStack(spacing: 2) {
                    ForEach(Array(categories.enumerated()), id: \.offset) { _, category in
                        let share =
                            category.percent.map { NSDecimalNumber(decimal: $0.decimalValue).doubleValue / 100 } ?? 0
                        Rectangle().fill(OverviewColors.category(category))
                            .frame(width: max(0, geometry.size.width * share - 2))
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 16).accessibilityHidden(true)
        }
    }
#endif
