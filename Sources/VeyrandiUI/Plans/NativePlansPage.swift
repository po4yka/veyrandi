#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Plans of the current book (F-200): the All, Purchases, and Expenses views, search, filters, the summary of
    /// active and on-hold plans, and the wishlist of purchase plans. Search and filters never change a plan or money.
    struct NativePlansPage: View {
        let root: RootDestination
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeCurrencySession) private var currencySession
        @State private var view = NativePlanDiscovery.View.all
        @State private var search = ""
        @State private var filters = NativePlanDiscovery.Filters()
        @State private var wishlistOnly = false
        @State private var filtering = false
        @State private var form: NativePlanFormRoute?
        @AccessibilityFocusState private var filtersFocused: Bool

        var body: some View {
            List {
                if let book = life?.book {
                    content(book)
                } else if life?.failure == .load {
                    Text.shell("Plans could not be opened.").accessibilityIdentifier("native.plans.failed")
                    Button {
                        Task { await life?.load() }
                    } label: {
                        Text.shell("Try again")
                    }
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(Text.shell("Plans"))
            .accessibilityIdentifier("native.plans")
            .searchable(text: $search, prompt: Text.shell("Search plans"))
            // Filters stay in the toolbar while a search is active, so search and filters combine.
            .searchPresentationToolbarBehavior(.avoidHidingContent)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        filtering = true
                    } label: {
                        Label {
                            Text.shell("Filters")
                        } icon: {
                            Image(
                                systemName: hasFilters
                                    ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease")
                        }
                    }
                    .accessibilityFocused($filtersFocused)
                    .accessibilityIdentifier("native.plans.filters")
                }
                ToolbarItem(placement: .secondaryAction) {
                    Toggle(isOn: $filters.showCancelled) { Text.shell("Show cancelled plans") }
                        .accessibilityIdentifier("native.plans.showCancelled")
                }
            }
            .sheet(isPresented: $filtering, onDismiss: focusFilters) { NativePlanFilterSheet(filters: $filters) }
            .sheet(item: $form) { NativePlanForm(route: $0, locale: locale) }
            .onChange(of: ledger.spaceID) { _, _ in clear() }
        }

        @ViewBuilder private func content(_ book: NativeLifeBook) -> some View {
            let results = results
            header(book, results: results)
            if book.plans.isEmpty {
                empty("No plans yet", detail: "Plan a purchase before you pay for it.", id: "native.plans.empty")
                createButtons(purchase: true, expense: true)
            } else if results.isEmpty, hasFilters {
                empty("No matching plans", detail: nil, id: "native.plans.empty.filtered")
                Section { clearButton.buttonStyle(.actionCapsule) }
                createButtons(purchase: true, expense: true)
            } else if results.isEmpty {
                empty(
                    view == .purchases ? "No purchases yet." : "No expenses yet.", detail: nil,
                    id: "native.plans.empty.view")
                Section {
                    Button {
                        view = .all
                    } label: {
                        Text.shell("Show all plans")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plans.showAll")
                }
                createButtons(purchase: view == .purchases, expense: view == .expenses)
            } else {
                if hasFilters { Section { clearButton } }
                Section {
                    ForEach(results) { row($0) }
                }
                createButtons(purchase: view != .expenses, expense: view != .purchases)
            }
        }

        private func header(_ book: NativeLifeBook, results: [NativePlan]) -> some View {
            Section {
                Picker(selection: $view) {
                    Text.shell("All plans").tag(NativePlanDiscovery.View.all)
                    Text.shell("Purchases").tag(NativePlanDiscovery.View.purchases)
                    Text.shell("Expenses").tag(NativePlanDiscovery.View.expenses)
                } label: {
                    Text.shell("Plans")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("native.plans.view")
                if view == .purchases {
                    Toggle(isOn: $wishlistOnly) { Text.shell("Wishlist") }
                        .toggleStyle(.button)
                        .frame(minHeight: 44)
                        .accessibilityHint(Text.shell("Shows the purchases you still want or postponed."))
                        .accessibilityIdentifier("native.plans.wishlist")
                }
                if !book.plans.isEmpty { summary(results) }
            }
        }

        private var clearButton: some View {
            Button {
                clear()
            } label: {
                Text.shell("Clear filters")
            }
            .accessibilityIdentifier("native.plans.clear")
        }

        private func focusFilters() { filtersFocused = true }

        private var results: [NativePlan] {
            guard let book = life?.book else { return [] }
            let found = NativePlanDiscovery.plans(book, view: view, search: search, filters: filters, locale: locale)
            guard wishlistOnly, view == .purchases else { return found }
            return found.filter { $0.wishlist == .wanted || $0.wishlist == .postponed }
        }

        private var hasFilters: Bool {
            filters != .init() || !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || (wishlistOnly && view == .purchases)
        }

        private func clear() {
            filters = .init()
            search = ""
            view = .all
            wishlistOnly = false
        }
    }

    extension NativePlansPage {
        /// The count and the estimated total. Hidden mode keeps the count in a sentence and shows no total.
        private func summary(_ plans: [NativePlan]) -> some View {
            let summary = NativePlanDiscovery.summary(plans, reporting: currencySession?.value?.reportingCurrency)
            return VStack(alignment: .leading, spacing: 4) {
                if hidden {
                    Text.shell("You have \(summary.count) plans.")
                } else {
                    LabeledContent {
                        if let total = summary.estimated {
                            NativePlanAmount(value: total)
                        } else {
                            Text.shell("Unavailable")
                        }
                    } label: {
                        Text.shell("Estimated total")
                    }
                    Group {
                        if summary.partial {
                            Text.shell("\(summary.count) plans · Partial")
                        } else {
                            Text.shell("\(summary.count) plans")
                        }
                    }
                    .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            // The name comes first; the combined count and total stay in the label.
            .accessibilityLabel { label in
                Text.shell("Plans summary")
                label
            }
            .accessibilityIdentifier("native.plans.summary")
        }

        private func row(_ plan: NativePlan) -> some View {
            NavigationLink(value: ShellRoute.plan(root: root, spaceID: ledger.spaceID.rawValue, planID: plan.id)) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: plan.name)
                        Spacer()
                        if let estimate = plan.estimate { NativePlanAmount(value: estimate) }
                    }
                    details(plan).font(.footnote).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
            .accessibilityIdentifier("native.plans.row.\(plan.id.uuidString)")
        }

        private func details(_ plan: NativePlan) -> Text {
            Text(verbatim: NativePlanText.details(plan, locale: locale).joined(separator: " · "))
        }

        private func empty(_ title: LocalizedStringKey, detail: LocalizedStringKey?, id: String) -> some View {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell(title).font(.headline)
                    if let detail { Text.shell(detail).foregroundStyle(.secondary) }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(id)
            }
        }

        @ViewBuilder private func createButtons(purchase: Bool, expense: Bool) -> some View {
            Section {
                if purchase {
                    Button {
                        form = .init(original: nil, purchase: true)
                    } label: {
                        Text.shell("New purchase")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(life?.isSaving != false)
                    .accessibilityIdentifier("native.plans.new.purchase")
                }
                if expense {
                    Button {
                        form = .init(original: nil, purchase: false)
                    } label: {
                        Text.shell("New expense or event")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(life?.isSaving != false)
                    .accessibilityIdentifier("native.plans.new.expense")
                }
            }
        }
    }
#endif
