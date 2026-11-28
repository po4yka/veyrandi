#if os(iOS)
    import Foundation
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetDetail: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let budgetID: EntityID<Budget>
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var editor: BudgetEditorRoute?
        @State private var cover: NativeBudgetCoverRoute?

        private var plan: BudgetPlan? {
            ledger.book?.planning.budgets.first { $0.budget.id == budgetID && $0.budget.metadata.state.isActive }
        }

        var body: some View {
            NativeBudgetContentViewport {
                List {
                    Group {
                        if let plan {
                            terms(plan)
                            if plan.budget.definition.mode == .expenseLimit {
                                NativeBudgetEnvelopeFiguresSection(plan: plan, cover: $cover)
                                NativeBudgetPaceSection(plan: plan, root: root)
                            }
                            periodRows(plan)
                            NativeBudgetRemoveSection(budgetID: budgetID)
                        } else {
                            Text.shell("Unavailable").foregroundStyle(Color.primary).lumenOpenRows()
                        }
                    }
                    .lumenListRows()
                }
                .scrollEdgeEffectStyle(.hard, for: .bottom)
                .accessibilityIdentifier("native.budget.detail")
            }
            .lumenPage()
            .navigationTitle(
                Text(
                    verbatim: NativePlanningOwnerLabel.text(
                        plan?.budget.definition.name ?? "", kind: .budget, hidden: hidden, locale: locale))
            )
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if let plan {
                    ToolbarItem(placement: .primaryAction) {
                        NativeBudgetEditButton(title: Localizer(locale: locale)("Edit")) {
                            editor = editorRoute(plan)
                        }
                    }
                }
            }
            .sheet(item: $editor) { route in NativeBudgetForm(input: route.input, locale: locale, draft: nil) }
            .sheet(item: $cover) { route in
                NativeBudgetCoverForm(
                    input: route.input, suggested: route.suggested, today: route.today, locale: locale)
            }
            .leavesWhenRemoved(plan?.budget.metadata.state.isActive)
        }

        private func terms(_ plan: BudgetPlan) -> some View {
            Section {
                Text.shell("Expense limit").font(.footnote).foregroundStyle(
                    Color("ShellSecondaryLabel", bundle: .module))
                LabeledContent {
                    Text(verbatim: plan.budget.definition.currency.code).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityElement(children: .combine)
                amount("Limit", plan.schedule.limit)
                LabeledContent {
                    NativeBudgetCycleLabel(cycle: plan.schedule.cycle).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Repeat every")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.budget.schedule")
                date("Anchor date", plan.schedule.anchor)
                date("Horizon end", plan.schedule.horizon.end)
                Text.shell(rolloverTitle(plan.schedule.rollover.mode))
                if plan.schedule.rollover.cap != nil { amount("Rollover cap", plan.schedule.rollover.cap) }
            }
        }

        @ViewBuilder private func periodRows(_ plan: BudgetPlan) -> some View {
            if let results = results(for: plan) {
                ForEach(plan.periods, id: \.id) { period in
                    Section {
                        dateRange(period.definition.dates)
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier(
                                "native.budget.period." + period.id.rawValue.uuidString + ".header")
                        if let result = results.first(where: { $0.period == period.id }) {
                            if hidden {
                                Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                            } else if result.isComplete {
                                quantity(
                                    "Spending", result.spending,
                                    identifier: "native.budget.period." + period.id.rawValue.uuidString + ".spending")
                                quantity(
                                    "Outgoing carry", result.carry,
                                    identifier: "native.budget.period." + period.id.rawValue.uuidString + ".carry")
                                quantity(
                                    "Remaining", result.remaining,
                                    identifier: "native.budget.period." + period.id.rawValue.uuidString + ".remaining")
                            } else {
                                Text.shell("Budget source inputs are incomplete.").foregroundStyle(Color.primary)
                            }
                        } else {
                            Text.shell("Unavailable").foregroundStyle(Color.primary)
                        }
                    }
                }
            } else {
                Text.shell("Budget source inputs are incomplete.")
            }
        }

        private func quantity(
            _ title: LocalizedStringKey, _ value: ExactQuantity?, identifier: String
        ) -> some View {
            let projection = value.flatMap { NativeBudgetAnalysis.recordedDisplayAmount($0) }
            return LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let projection {
                    Text(
                        verbatim: (projection.quantization.wasRounded ? "≈ " : "")
                            + Localizer(locale: locale).money(projection.money)
                    ).monospacedDigit().foregroundStyle(Color.primary)
                        .accessibilityIdentifier(identifier + ".value")
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title).accessibilityIdentifier(identifier + ".label")
            }
            .accessibilityElement(children: .combine)
        }

        private func results(for plan: BudgetPlan) -> [BudgetPeriodCalculation]? {
            guard let read = ledger.financialRead, let day = NativeFinancialDay.current(referenceDate) else {
                return nil
            }
            do {
                return try NativeBudgetAnalysis.evaluate(
                    plan, read: read, cutoff: day, rates: currency?.value?.activeRates ?? []
                ).calculation.value
            } catch {
                NativeFailureLog.record("budget detail evaluation", error)
                return nil
            }
        }

        private func editorRoute(_ plan: BudgetPlan) -> BudgetEditorRoute? {
            do {
                return .init(input: try NativeBudgetInput(editing: plan))
            } catch {
                NativeFailureLog.record("budget detail editor", error)
                return editor
            }
        }

        @ViewBuilder private func dateRange(_ range: FinancialDateRange) -> some View {
            let start = NativeFinancialDay.display(range.start)
            let end = NativeFinancialDay.display(range.end)
            if let start, let end {
                Text(
                    verbatim: start.formatted(.dateTime.locale(locale).year().month().day()) + " – "
                        + end.formatted(.dateTime.locale(locale).year().month().day())
                ).foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.budget.period")
            }
        }

        private func amount(_ title: LocalizedStringKey, _ money: Money?) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let money {
                    Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit().foregroundStyle(
                        Color.primary)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
        }

        private func date(_ title: LocalizedStringKey, _ day: FinancialDate) -> some View {
            LabeledContent {
                if let date = NativeFinancialDay.display(day) {
                    Text(date, format: .dateTime.year().month().day()).foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
        }

        private func rolloverTitle(_ mode: RolloverMode) -> LocalizedStringKey {
            switch mode {
            case .none: "No rollover"
            case .positiveOnly: "Positive rollover"
            case .signed: "Signed rollover"
            }
        }
    }

    private struct NativeBudgetContentViewport<Content: View>: UIViewControllerRepresentable {
        let content: Content

        init(@ViewBuilder content: () -> Content) {
            self.content = content()
        }

        func makeUIViewController(context: UIViewControllerRepresentableContext<Self>) -> NativeBudgetContentController<
            Content
        > {
            NativeBudgetContentController(content: content, environment: context.environment)
        }

        func updateUIViewController(
            _ controller: NativeBudgetContentController<Content>, context: UIViewControllerRepresentableContext<Self>
        ) {
            controller.update(content: content, environment: context.environment)
        }

        static func dismantleUIViewController(_ controller: NativeBudgetContentController<Content>, coordinator: ()) {
            controller.removeContent()
        }
    }

    private struct NativeBudgetHostedContent<Content: View>: View {
        let content: Content
        let environment: EnvironmentValues

        var body: some View { content.environment(\.self, environment) }
    }

    @MainActor
    private final class NativeBudgetContentController<Content: View>: UIViewController {
        private let host: UIHostingController<NativeBudgetHostedContent<Content>>

        init(content: Content, environment: EnvironmentValues) {
            host = UIHostingController(rootView: NativeBudgetHostedContent(content: content, environment: environment))
            super.init(nibName: nil, bundle: nil)
            host.safeAreaRegions = []
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { return nil }

        override func loadView() {
            view = UIView()
            view.backgroundColor = .clear
            host.view.backgroundColor = .clear
            view.clipsToBounds = true
            addChild(host)
            host.view.clipsToBounds = true
            host.view.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(host.view)
            let safeArea = view.safeAreaLayoutGuide
            NSLayoutConstraint.activate([
                host.view.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
                host.view.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
                host.view.topAnchor.constraint(equalTo: safeArea.topAnchor),
                host.view.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor),
            ])
            host.didMove(toParent: self)
        }

        func update(content: Content, environment: EnvironmentValues) {
            host.rootView = NativeBudgetHostedContent(content: content, environment: environment)
        }

        func removeContent() {
            guard host.parent === self else { return }
            host.willMove(toParent: nil)
            host.view.removeFromSuperview()
            host.removeFromParent()
        }
    }

    extension NativeBudgetAnalysis {
        static func recordedDisplayAmount(_ quantity: ExactQuantity) -> QuantizedMoney? {
            do {
                return try displayAmount(quantity)
            } catch {
                NativeFailureLog.record("budget display amount", error)
                return nil
            }
        }
    }

    struct BudgetEditorRoute: Identifiable {
        let input: NativeBudgetInput
        var id: UUID { input.operationID }
    }
#endif
