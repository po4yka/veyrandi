#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewCategories: View {
        let snapshot: NativeOverviewSnapshot
        let weekly: Bool
        var fullList = false
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        private var categories: [NativeOverviewCategory] {
            weekly ? snapshot.week.categories : snapshot.categories
        }

        private var visible: [NativeOverviewCategory] {
            fullList ? categories : Array(categories.prefix(4))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                if !fullList {
                    NavigationLink {
                        ScrollView {
                            NativeOverviewCategories(snapshot: snapshot, weekly: weekly, fullList: true).padding(20)
                        }
                        .navigationTitle(Text.shell("Categories")).toolbarTitleDisplayMode(.inline)
                    } label: {
                        OverviewSectionTitle(key: "Categories")
                    }
                }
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
                    ForEach(Array(visible.enumerated()), id: \.offset) { _, category in
                        NavigationLink {
                            NativeOverviewSourceRecords(eventIDs: Set(category.eventIDs), title: "Category")
                        } label: {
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
