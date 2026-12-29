#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlansPage: View {
        let root: RootDestination
        @Environment(\.nativeLifeSession) var life
        @Environment(\.nativePurchases) var purchases
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.accessibilityReduceMotion) var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @State var view = NativePlanDiscovery.View.all
        @State private var search = ""
        @State private var searching = false
        @State private var filters = NativePlanDiscovery.Filters()
        @State private var wishlistOnly = false
        @State private var filtering = false
        @State var form: NativePlanFormRoute?
        @State var undo: NativePlanUndo?
        @State var checking = false
        @State private var templates = false
        @State private var chosen: NativePlan?
        @State var held: NativePlanVacancy?
        @State var first: NativePlanFirst?
        @State var known: Set<UUID> = []
        @AccessibilityFocusState private var filtersFocused: Bool
        @AccessibilityFocusState var focusedPlan: UUID?

        var body: some View {
            LumenList {
                if let book = life?.book {
                    if held == nil { NativePlanUndoRow(undo: $undo) }
                    content(book)
                } else if life?.failure == .load {
                    Text.shell("Plans could not be opened.").accessibilityIdentifier("native.plans.failed")
                        .lumenOpenRows()
                    Button {
                        Task { await life?.load() }
                    } label: {
                        Text.shell("Retry")
                    }
                    .buttonStyle(.actionCapsule)
                    .lumenOpenRows()
                } else {
                    LumenWaitRows()
                }
            }
            .navigationTitle(Text.shell("Plans"))
            .toolbarTitleDisplayMode(searching ? .inline : .automatic)
            .accessibilityIdentifier("native.plans")
            .background {
                if hasPlans {
                    Color.clear
                        .searchable(text: $search, isPresented: $searching, prompt: Text.shell("Search plans"))
                        .searchPresentationToolbarBehavior(.avoidHidingContent)
                }
            }
            .toolbar { if hasPlans || !templateList.isEmpty { tools } }
            .sheet(isPresented: $filtering, onDismiss: focusFilters) { NativePlanFilterSheet(filters: $filters) }
            .sheet(item: $form, onDismiss: landSaved) { route in
                NativePlanForm(route: withUndo(route), locale: locale)
            }
            .sheet(isPresented: $templates, onDismiss: openChosen) { NativePlanTemplatesSheet { chosen = $0 } }
            .sheet(isPresented: $checking, onDismiss: landChecked) {
                if let purchases { NativePurchaseCheckForm(session: purchases) }
            }
            .onChange(of: life?.book?.plans.isEmpty) { _, empty in if empty == true { clear() } }
            .onChange(of: hasPlans) { _, shown in if !shown { searching = false } }
            .onChange(of: ledger.spaceID) { _, _ in
                clear()
                undo = nil
                held = nil
                first = nil
            }
        }

        @ToolbarContentBuilder private var tools: some ToolbarContent {
            if hasPlans {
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
                        .accessibilityIdentifier("native.plans.check").nativeWriteControl()
                    }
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
            if hasPlans {
                ToolbarItem(placement: .secondaryAction) {
                    Toggle(isOn: $filters.showCancelled) { Text.shell("Show cancelled plans") }
                        .accessibilityIdentifier("native.plans.showCancelled")
                }
            }
        }

        @ViewBuilder private func content(_ book: NativeLifeBook) -> some View {
            let results = held == nil ? matches : []
            if !results.isEmpty || view != .all || hasFilters { header(results: results) }
            if hasFilters, !results.isEmpty { Section { clearButton } }
            Section {
                let slots = slots(results)
                let shown = slots.compactMap(\.plan)
                let figures = shown.isEmpty ? nil : portfolio(shown)?.plans
                let open = waits
                ForEach(slots) { slot in
                    path(slot.plan, open: open, cash: slot.plan.flatMap { figures?[$0.id]?.cost.cash })
                        .accessibilityFocused($focusedPlan, equals: slot.plan?.id)
                }
            }
            if !results.isEmpty || hasFilters {
                Section {
                    if view != .expenses { create(.purchase) }
                    if view != .purchases { create(.expense) }
                }
            }
        }

        private func header(results: [NativePlan]) -> some View {
            Section {
                Picker(selection: $view) {
                    LumenWords("All plans").tag(NativePlanDiscovery.View.all)
                    LumenWords("Purchases").tag(NativePlanDiscovery.View.purchases)
                    LumenWords("Expenses").tag(NativePlanDiscovery.View.expenses)
                    LumenWords("Waiting").tag(NativePlanDiscovery.View.waiting)
                } label: {
                    Text.shell("Plans")
                }
                .lumenSegmentedPicker()
                .accessibilityIdentifier("native.plans.view")
                if view == .purchases {
                    Toggle(isOn: $wishlistOnly) { Text.shell("Wishlist") }
                        .toggleStyle(ShellChipToggleStyle())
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
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.plans.clear")
        }

        private func focusFilters() { filtersFocused = true }

        var matches: [NativePlan] {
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

        var hasFilters: Bool {
            filters != .init() || !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || (wishlistOnly && view == .purchases)
        }

    }

    extension NativePlansPage {
        func clear() {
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

        func row(_ plan: NativePlan, cash: Money?) -> some View {
            NavigationLink(value: ShellRoute.plan(root: root, spaceID: ledger.spaceID.rawValue, planID: plan.id)) {
                VStack(alignment: .leading, spacing: 2) {
                    let line =
                        textSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                        : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
                    line {
                        Text(verbatim: NativeNameMask.name(plan.name, hidden: hidden)).frame(
                            maxWidth: .infinity, alignment: .leading)
                        if let cash {
                            NativePlanAmount(value: cash, meaning: .cost, today: ledger.financialDay(referenceDate))
                        }
                    }
                    Group {
                        let wait = waits[plan.id]
                        if view != .waiting || wait == nil { details(plan) }
                        if let wait { NativeWaitStatusText(wait: wait, now: ledger.now()) }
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
            hold()
            form = .init(original: nil, purchase: plan.kind == .purchase, copy: plan)
        }

        private func details(_ plan: NativePlan) -> Text {
            Text(verbatim: NativePlanText.details(plan, locale: locale).joined(separator: " · "))
        }
    }
#endif
