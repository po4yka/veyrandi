#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Plans of the current book (F-200): the All, Purchases, and Expenses views, search, filters, the summary of
    /// active and on-hold plans, and the wishlist of purchase plans. Search and filters never change a plan or money.
    struct NativePlansPage: View {
        let root: RootDestination
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativePurchases) private var purchases
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var view = NativePlanDiscovery.View.all
        @State private var search = ""
        @State private var filters = NativePlanDiscovery.Filters()
        @State private var wishlistOnly = false
        @State private var filtering = false
        @State private var form: NativePlanFormRoute?
        @State private var undo: NativePlanUndo?
        @State private var checking = false
        @State private var templates = false
        @State private var chosen: NativePlan?
        @AccessibilityFocusState private var filtersFocused: Bool

        var body: some View {
            List {
                if let book = life?.book {
                    NativePlanUndoRow(undo: $undo)
                    content(book)
                } else if life?.failure == .load {
                    Text.shell("Plans could not be opened.").accessibilityIdentifier("native.plans.failed")
                    Button {
                        Task { await life?.load() }
                    } label: {
                        Text.shell("Retry")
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
                if purchases != nil {
                    ToolbarItem(placement: .secondaryAction) {
                        Button {
                            checking = true
                        } label: {
                            Text.shell("Check a purchase")
                        }
                        .accessibilityIdentifier("native.plans.check")
                    }
                }
                ToolbarItem(placement: .secondaryAction) {
                    Button {
                        templates = true
                    } label: {
                        Text.shell("Templates")
                    }
                    .accessibilityIdentifier("native.plans.templates")
                }
                ToolbarItem(placement: .secondaryAction) {
                    Toggle(isOn: $filters.showCancelled) { Text.shell("Show cancelled plans") }
                        .accessibilityIdentifier("native.plans.showCancelled")
                }
            }
            .sheet(isPresented: $filtering, onDismiss: focusFilters) { NativePlanFilterSheet(filters: $filters) }
            .sheet(item: $form) { route in
                NativePlanForm(route: withUndo(route), locale: locale)
            }
            .sheet(isPresented: $templates, onDismiss: openChosen) { NativePlanTemplatesSheet { chosen = $0 } }
            .sheet(isPresented: $checking) {
                if let purchases { NativePurchaseCheckForm(session: purchases) }
            }
            .onChange(of: ledger.spaceID) { _, _ in
                clear()
                // The Undo of a plan of the other book does not belong to this one.
                undo = nil
            }
        }

        @ViewBuilder private func content(_ book: NativeLifeBook) -> some View {
            let results = results
            header(book, results: results)
            if book.plans.isEmpty {
                empty("No plans yet", detail: "Plan a purchase before you pay for it.", id: "native.plans.empty")
                checkButton
                createButtons(purchase: true, expense: true)
            } else if results.isEmpty, hasFilters {
                empty("No matching plans", detail: nil, id: "native.plans.empty.filtered")
                Section { clearButton.buttonStyle(.actionCapsule) }
                createButtons(purchase: true, expense: true)
            } else if results.isEmpty, view == .waiting {
                empty(
                    "Nothing is waiting. Check a purchase before you buy.", detail: nil,
                    id: "native.plans.empty.waiting")
                checkButton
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
                    let figures = portfolio(results)?.plans
                    ForEach(results) { row($0, cash: figures?[$0.id]?.cost.cash) }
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
                    Text.shell("Waiting").tag(NativePlanDiscovery.View.waiting)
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
                if !book.plans.isEmpty, let portfolio = portfolio(results) { summary(portfolio) }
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
            if view == .waiting {
                let open = Set(waits.keys)
                return found.filter { open.contains($0.id) }
            }
            guard wishlistOnly, view == .purchases else { return found }
            return found.filter { $0.wishlist == .wanted || $0.wishlist == .postponed }
        }

        /// The open waits by plan.
        private var waits: [UUID: NativePurchaseWait] {
            let open = purchases.map { NativePurchasePlans.waiting($0.book) } ?? []
            return Dictionary(open.map { ($0.plan, $0) }, uniquingKeysWith: { _, last in last })
        }

        @ViewBuilder private var checkButton: some View {
            if purchases != nil {
                Section {
                    Button {
                        checking = true
                    } label: {
                        Text.shell("Check a purchase")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plans.checkEmpty")
                }
            }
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
        private func portfolio(_ plans: [NativePlan]) -> NativePlanPortfolio? {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate),
                let reporting = currencySession?.value?.reportingCurrency ?? plans.lazy.compactMap(\.currency).first
            else { return nil }
            return try? NativePlanAnalysis.portfolio(
                plans, read: read, cutoff: today, rates: currencySession?.value?.activeRates ?? [],
                reporting: reporting)
        }

        @ViewBuilder private func summary(_ summary: NativePlanPortfolio) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                if hidden {
                    Text.shell("You have \(summary.count) plans.")
                } else {
                    LabeledContent {
                        NativePlanAmount(value: summary.estimated)
                    } label: {
                        Text.shell("Estimated total")
                    }
                    if !summary.paid.amount.isZero { summaryFigure("Paid", summary.paid) }
                    if !summary.assigned.amount.isZero { summaryFigure("Assigned", summary.assigned) }
                    if !summary.stillToPay.amount.isZero { summaryFigure("Still to pay", summary.stillToPay) }
                    if !summary.shortage.amount.isZero { summaryFigure("Shortage", summary.shortage) }
                    if !summary.exposure.amount.isZero { summaryFigure("Refundable exposure", summary.exposure) }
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

        private func summaryFigure(_ title: LocalizedStringKey, _ value: Money) -> some View {
            LabeledContent {
                NativePlanAmount(value: value)
            } label: {
                Text.shell(title)
            }
        }

        private func row(_ plan: NativePlan, cash: Money?) -> some View {
            NavigationLink(value: ShellRoute.plan(root: root, spaceID: ledger.spaceID.rawValue, planID: plan.id)) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: plan.name)
                        Spacer()
                        if let cash { NativePlanAmount(value: cash) }
                    }
                    Group {
                        if view == .waiting, let wait = waits[plan.id] {
                            NativeWaitStatusText(wait: wait)
                        } else {
                            details(plan)
                        }
                    }
                    .font(.footnote).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
            .accessibilityIdentifier("native.plans.row.\(plan.id.uuidString)")
        }

        /// The templates sheet closes first; the form opens after it with the new plan of the template.
        private func openChosen() {
            guard let plan = chosen else { return }
            chosen = nil
            form = .init(original: nil, purchase: plan.kind == .purchase, copy: plan)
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
                    .accessibilityIdentifier("native.plans.new.purchase").nativeWriteControl()
                }
                if expense {
                    Button {
                        form = .init(original: nil, purchase: false)
                    } label: {
                        Text.shell("New expense or event")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(life?.isSaving != false)
                    .accessibilityIdentifier("native.plans.new.expense").nativeWriteControl()
                }
            }
        }
    }

    extension NativePlansPage {
        /// The form reports its save here, so the page shows Undo.
        fileprivate func withUndo(_ route: NativePlanFormRoute) -> NativePlanFormRoute {
            var route = route
            route.saved = { undo = $0 }
            return route
        }
    }
#endif
