#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCatalogUse: Equatable {
        let categories: [EntityID<VeyrandiCore.Category>: Int]
        let tags: [EntityID<Tag>: Int]

        init(_ book: LedgerBook?) {
            var categories: [EntityID<VeyrandiCore.Category>: Int] = [:]
            var tags: [EntityID<Tag>: Int] = [:]
            for event in book?.events ?? [] where event.metadata.state.hasFinancialEffect {
                for id in Set(event.content.classifications.compactMap { $0.category?.id }) {
                    categories[id, default: 0] += 1
                }
                for id in Set(event.content.tagLinks.map(\.tag.id)) { tags[id, default: 0] += 1 }
            }
            self.categories = categories
            self.tags = tags
        }

        func parts(_ order: [VeyrandiCore.Category]) -> [LumenStripPart<EntityID<VeyrandiCore.Category>>] {
            let used = order.filter { (categories[$0.id] ?? 0) > 0 }
            let total = Double(used.reduce(0) { $0 + (categories[$1.id] ?? 0) })
            return used.map {
                .init(
                    key: $0.id, fraction: Double(categories[$0.id] ?? 0) / total,
                    color: OverviewColors.category($0.color))
            }
        }
    }

    struct NativeCatalogPalette: View {
        let categories: [VeyrandiCore.Category]
        let use: NativeCatalogUse
        let held: Bool
        @Environment(\.amountsHidden) private var hidden
        @State private var shown: [LumenStripPart<EntityID<VeyrandiCore.Category>>]?
        @State private var selection: EntityID<VeyrandiCore.Category>?

        var body: some View {
            let parts = use.parts(categories)
            VStack(alignment: .leading, spacing: 4) {
                LumenCategoryStrip(parts: hidden ? [] : shown ?? parts, selection: $selection) { _, _ in EmptyView() }
                if hidden {
                    Text.shell("Amounts are hidden").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                } else if let category = categories.first(where: { $0.id == selection }) {
                    HStack(spacing: 8) {
                        Text(verbatim: category.name).frame(maxWidth: .infinity, alignment: .leading)
                        Text.shell("\(use.categories[category.id] ?? 0) records").monospacedDigit()
                    }
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .accessibilityHidden(true)
                }
            }
            .onChange(of: parts, initial: true) { if !held { shown = parts } }
            .onChange(of: held) { if !held { shown = parts } }
        }
    }
#endif
