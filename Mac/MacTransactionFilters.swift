import SwiftUI
import VeyrandiCore

struct MacCategoryFilter: View {
    let book: LedgerBook
    @Binding var category: ScopedReference<VeyrandiCore.Category>?
    let labeled: Bool

    private var categories: [VeyrandiCore.Category] {
        book.catalog.categories.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        Picker("Category", selection: $category) {
            Text(labeled ? LocalizedStringKey("All") : "All categories")
                .tag(Optional<ScopedReference<VeyrandiCore.Category>>.none)
            ForEach(categories, id: \.id) { item in
                Text(verbatim: item.name)
                    .tag(Optional(ScopedReference<VeyrandiCore.Category>(spaceID: book.spaceID, id: item.id)))
            }
        }
        .frame(maxWidth: 200)
        .accessibilityIdentifier("categoryFilter")
    }
}

struct MacCategorySort: View {
    @Binding var sort: [KeyPathComparator<MacTransaction>]
    let labeled: Bool

    var body: some View {
        if labeled {
            toggle.labelStyle(.titleAndIcon)
        } else {
            toggle.labelStyle(.iconOnly)
        }
    }

    private var toggle: some View {
        Toggle(
            "Sort by category", systemImage: "arrow.up.arrow.down",
            isOn: Binding(
                get: { sort.first?.keyPath == \MacTransaction.category },
                set: { byCategory in
                    sort = [
                        byCategory
                            ? KeyPathComparator(\MacTransaction.category, order: .forward)
                            : KeyPathComparator(\MacTransaction.date, order: .reverse)
                    ]
                })
        )
        .toggleStyle(.button).macSolidTint()
        .help("Sort by category")
        .accessibilityIdentifier("sortByCategory")
    }
}
