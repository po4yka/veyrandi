#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
            LumenList {
                if let book = life?.book {
                    NativePlanUndoRow(undo: $undo)
                    content(book)
                } else if life?.failure == .load {
                    Text.shell("Plans could not be opened.").accessibilityIdentifier("native.plans.failed")
                        .lumenOpenRows()
                    Button {
                        Task { await life?.load() }
                    } label: {
                        Text.shell("Retry")
                    }
                    .lumenOpenRows()
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(Text.shell("Plans"))
            .accessibilityIdentifier("native.plans")
            .searchable(text: $search, prompt: Text.shell("Search plans"))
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
                undo = nil
            }
        }

        @ViewBuilder private func content(_ book: NativeLifeBook) -> some View {
            let results = results
            header(results: results)
            if results.isEmpty, view == .all, !hasFilters {
                empty(book.plans.isEmpty ? "No plans yet" : "No current plans", id: "native.plans.empty")
                createButtons(purchase: true, expense: true)
                checkButton
            } else if results.isEmpty, hasFilters {
                empty("No matching plans", id: "native.plans.empty.filtered")
                Section { clearButton.buttonStyle(.actionCapsule) }
                createButtons(purchase: view != .expenses, expense: view != .purchases)
            } else if results.isEmpty, view == .waiting {
                empty(
                    "Nothing is waiting. Check a purchase before you buy.",
                    id: "native.plans.empty.waiting")
                checkButton
            } else if results.isEmpty {
                empty(
                    view == .purchases ? "No purchases yet." : "No expenses yet.",
                    id: "native.plans.empty.view")
                createButtons(purchase: view == .purchases, expense: view == .expenses)
                if !book.plans.isEmpty {
                    Section {
                        Button {
                            view = .all
                        } label: {
                            Text.shell("Show all plans")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.plans.showAll")
                    }
                }
            } else {
                if hasFilters { Section { clearButton } }
                Section {
                    let figures = portfolio(results)?.plans
                    ForEach(results) { row($0, cash: figures?[$0.id]?.cost.cash) }
                }
                createButtons(purchase: view != .expenses, expense: view != .purchases)
            }
        }

        private func header(results: [NativePlan]) -> some View {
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
                if !results.isEmpty, let portfolio = portfolio(results) { summary(portfolio) }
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

    }

    extension NativePlansPage {
        private func clear() {
            filters = .init()
            search = ""
            view = .all
            wishlistOnly = false
        }

        private func portfolio(_ plans: [NativePlan]) -> NativePlanPortfolio? {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate),
                let reporting = currencySession?.value?.reportingCurrency ?? plans.lazy.compactMap(\.currency).first
            else { return nil }
            return NativePlanAnalysis.portfolioResult(
                plans, read: read, cutoff: today, rates: currencySession?.value?.activeRates ?? [],
                reporting: reporting)
        }

        @ViewBuilder private func summary(_ summary: NativePlanPortfolio) -> some View {
            let counts = summary.count != .zero || summary.drafts == .zero
            VStack(alignment: .leading, spacing: 4) {
                if hidden {
                    if counts { Text.shell("You have \(summary.count) plans.") }
                    if summary.drafts > 0 { Text.shell("\(summary.drafts) drafts not counted") }
                } else {
                    if counts { figures(summary) }
                    if summary.drafts > 0 { drafts(summary) }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel { label in
                Text.shell("Plans summary")
                label
            }
            .accessibilityIdentifier("native.plans.summary")
        }

        @ViewBuilder private func figures(_ summary: NativePlanPortfolio) -> some View {
            LabeledContent {
                NativePlanAmount(value: summary.estimated, meaning: .cost, today: ledger.financialDay(referenceDate))
            } label: {
                Text.shell("Estimated total")
            }
            if !summary.paid.amount.isZero { summaryFigure("Paid", summary.paid) }
            if !summary.assigned.amount.isZero { summaryFigure("Money set aside", summary.assigned) }
            if !summary.stillToPay.amount.isZero { summaryFigure("Still to pay", summary.stillToPay) }
            if !summary.shortage.amount.isZero { summaryFigure("Shortage", summary.shortage) }
            if let exposure = summary.exposure, !exposure.amount.isZero {
                summaryFigure("Deposits not yet returned", exposure)
            }
            Group {
                if summary.partial {
                    Text.shell("\(summary.count) plans · Partial")
                } else {
                    Text.shell("\(summary.count) plans")
                }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        @ViewBuilder private func drafts(_ summary: NativePlanPortfolio) -> some View {
            if let amount = summary.draftsEstimated {
                LabeledContent {
                    NativePlanAmount(value: amount, meaning: .cost, today: ledger.financialDay(referenceDate))
                } label: {
                    Text.shell("\(summary.drafts) drafts not counted")
                }
                .accessibilityIdentifier("native.plans.summary.drafts")
            } else {
                Text.shell("\(summary.drafts) drafts not counted")
                    .accessibilityIdentifier("native.plans.summary.drafts")
            }
        }

        private func summaryFigure(_ title: LocalizedStringKey, _ value: Money) -> some View {
            LabeledContent {
                NativePlanAmount(value: value, meaning: .cost, today: ledger.financialDay(referenceDate))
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
                        if let cash {
                            NativePlanAmount(value: cash, meaning: .cost, today: ledger.financialDay(referenceDate))
                        }
                    }
                    Group {
                        if view == .waiting, let wait = waits[plan.id] {
                            NativeWaitStatusText(wait: wait, now: ledger.now())
                        } else {
                            details(plan)
                        }
                    }
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                .accessibilityElement(children: .combine)
            }
            .accessibilityIdentifier("native.plans.row.\(plan.id.uuidString)")
        }

        private func openChosen() {
            guard let plan = chosen else { return }
            chosen = nil
            form = .init(original: nil, purchase: plan.kind == .purchase, copy: plan)
        }

        private func details(_ plan: NativePlan) -> Text {
            Text(verbatim: NativePlanText.details(plan, locale: locale).joined(separator: " · "))
        }

        private func empty(_ title: LocalizedStringKey, id: String) -> some View {
            Section {
                Text.shell(title).accessibilityIdentifier(id)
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
                        Text.shell("New planned expense")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(life?.isSaving != false)
                    .accessibilityIdentifier("native.plans.new.expense").nativeWriteControl()
                }
            }
        }
    }

    extension NativePlansPage {
        fileprivate func withUndo(_ route: NativePlanFormRoute) -> NativePlanFormRoute {
            var route = route
            route.saved = { undo = $0 }
            return route
        }
    }
#endif
