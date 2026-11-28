#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCashBudgetUseForm: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeBudgetUndoNotice.self) private var notice: NativeBudgetUndoNotice?
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var displayLocale
        @Environment(\.nativeCurrencySession) private var rateSession
        @State private var input: NativeCashBudgetUseInput
        @State private var amountText = ""
        @State private var actualKey: String?
        @State private var submission: NativeCashBudgetUseSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @State private var typedAmount = false
        @FocusState private var focused: Bool
        @State private var recovery: NativePlanningDraftSession?
        private let restoring: NativePlanningDraft?
        private let inputLocale: Locale
        private let isRelease: Bool
        private var saved: Bool { submission?.saved == true || recovery?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        private var prepared: NativeCashBudgetUsePrepared? { submission?.pending }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }
        private var currency: Currency? { input.budget.plan.budget.definition.currency }

        init(input: NativeCashBudgetUseInput, locale: Locale, draft: NativePlanningDraft?) {
            _input = State(initialValue: input); inputLocale = locale; restoring = draft
            if case .released = input.choice { isRelease = true } else { isRelease = false }
            if case .cashUse(_, let text) = draft?.content { _amountText = State(initialValue: text) }
            if case .consumed(_, let component) = input.choice {
                _actualKey = State(initialValue: component.rawValue.uuidString)
            }
        }

        var body: some View {
            NavigationStack {
                Group {
                    if saved {
                        completion
                    } else if recovery == nil || (recovery?.busy == true && submission == nil) {
                        ProgressView()
                    } else {
                        editor
                    }
                }
                .navigationTitle(Text.shell(isRelease ? "Release reserved cash" : "Use reserved cash"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if !saved {
                        NativePlanningPauseAction(recovery: recovery, busy: busy) { dismiss() }
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                askDiscard = true
                            } label: {
                                Text.shell("Cancel")
                            }
                            .disabled(busy || failure == .unknownOutcome)
                        }
                        if focused {
                            ToolbarItem(placement: .confirmationAction) {
                                Button {
                                    focused = false
                                } label: {
                                    Text.shell("Done")
                                }
                                .accessibilityIdentifier("native.budget.cash.use.inputDone")
                            }
                        }
                    }
                }
            }
            .nativePlanningDraftLifecycle(
                recovery: $recovery, restoring: restoring, input: rawContent, locale: inputLocale
            )
            .interactiveDismissDisabled(!saved)
            .onChange(of: saved) { _, isSaved in if isSaved { notice?.clear() } }
            .onChange(of: focused) { _, _ in typedAmount = false }
            .onChange(of: hidden) { _, _ in
                focused = false; typedAmount = false
            }
            .onChange(of: actualKey) { _, key in
                guard !isRelease else { return }
                focused = false
                if let key, let actual = eligibleActuals.first(where: { $0.component.id.rawValue.uuidString == key }) {
                    input.choice = .consumed(event: actual.event, component: actual.component.id)
                } else {
                    input.choice = nil
                }
            }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task {
                        if let submission, !(await submission.reviewAgain()) { return }
                        guard await recovery?.discard() == true else { return }
                        dismiss()
                    }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }

        private var editor: some View {
            LumenForm {
                Section {
                    Text(verbatim: shell.space.name)
                    Text(
                        verbatim: NativePlanningOwnerLabel.text(
                            input.budget.target.name, kind: .budget, hidden: hidden, locale: displayLocale))
                    LabeledContent {
                        Text(verbatim: currency?.code ?? "").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Currency")
                    }
                    LabeledContent {
                        Text(verbatim: inputLocale.decimalSeparator ?? ".").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Decimal separator")
                    }
                    amountField
                    fundingSource
                    money("Assigned", input.allocation.assignment.money)
                    useChoice
                    outstanding
                    periodTerms
                    LabeledContent {
                        if let date = NativeFinancialDay.display(input.cutoff) {
                            Text(verbatim: date.formatted(.dateTime.locale(inputLocale).year().month().day()))
                        } else {
                            Text.shell("Unavailable")
                        }
                    } label: {
                        Text.shell("Reviewed day")
                    }
                    LabeledContent {
                        Text(verbatim: input.timeZoneIdentifier).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Financial timezone")
                    }
                    Text.shell(isRelease ? "Released funding" : "Consumed funding")
                        .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                }.disabled(busy || prepared != nil)
                NativePlanningDraftFailure(recovery: recovery)
                if invalid || failure != nil { failureSection }
            }
            .accessibilityIdentifier("native.budget.cash.use.form")
            .safeAreaBar(edge: .bottom) {
                Button {
                    save()
                } label: {
                    Text.shell(
                        prepared == nil
                            ? (isRelease ? "Release reserved cash" : "Match recorded spending")
                            : "Retry original save"
                    )
                    .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(busy || ledger.isSaving || ledger.isLoading || (prepared == nil && amount == nil))
                .accessibilityIdentifier("native.budget.cash.use.confirm").padding()
            }
        }

        private var amountField: some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { !hidden || (focused && typedAmount) ? amountText : "" },
                        set: { value in
                            guard !hidden || focused else { return }
                            typedAmount = true; amountText = value
                        })
                ) { Text.shell("Amount").foregroundStyle(Lumen.secondaryInk) }
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                .focused($focused).accessibilityIdentifier("native.budget.cash.use.amount")
            } label: {
                Text.shell("Amount")
            }
        }

    }

    extension NativeCashBudgetUseForm {
        private var failureSection: some View {
            Section {
                Text.shell(
                    failure == .unknownOutcome
                        ? "The save outcome is unknown. Retry the original command or check its outcome."
                        : "Check the funding use and current backing. Your entries remain available.")
                if prepared != nil || invalid, failure != .unknownOutcome {
                    Button {
                        Task { await reviewAgain() }
                    } label: {
                        Text.shell("Review changes")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
            .accessibilityIdentifier("native.budget.cash.use.failure")
        }

        private var completion: some View {
            LumenForm {
                Section {
                    Text.shell(isRelease ? "Reservation released" : "Recorded spending matched")
                        .accessibilityIdentifier("native.budget.cash.use.saved")
                }
                Section {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }
                    .accessibilityIdentifier("native.budget.cash.use.done")
                }
            }
        }

    }

    extension NativeCashBudgetUseForm {
        private var fundingSource: some View {
            LabeledContent {
                NativeFundingSourceLabel(source: input.allocation.assignment.source, book: ledger.book)
            } label: {
                Text.shell("Funding source")
            }
        }
        @ViewBuilder private var useChoice: some View {
            if isRelease {
                if input.allocation.assignment.protected { protectedConfirmation }
            } else {
                actualPicker
                if eligibleActuals.isEmpty { Text.shell("No matching records").foregroundStyle(Lumen.secondaryInk) }
            }
        }
        private var protectedConfirmation: some View {
            Toggle(
                isOn: Binding(
                    get: {
                        if case .released(let confirmed) = input.choice { return confirmed }
                        return false
                    },
                    set: { input.choice = .released(confirmedProtectedRelease: $0) })
            ) { Text.shell("Confirm release of protected funding") }
            .accessibilityIdentifier("native.budget.cash.use.confirmProtected")
        }
        private var actualPicker: some View {
            Picker(selection: $actualKey) {
                Text.shell("Choose actual record").tag(Optional<String>.none)
                ForEach(Array(eligibleActuals.enumerated()), id: \.element.component.id) { index, actual in
                    Text(verbatim: actualLabel(actual))
                        .tag(Optional(actual.component.id.rawValue.uuidString))
                        .accessibilityIdentifier(
                            index == 0
                                ? "native.budget.cash.use.actual.first"
                                : "native.budget.cash.use.actual." + actual.component.id.rawValue.uuidString)
                }
            } label: {
                Text.shell("Choose actual record")
            }
            .accessibilityIdentifier("native.budget.cash.use.actual")
        }
        private var outstanding: some View {
            let captured = evaluation
            return Group {
                money("Outstanding", captured?.funding?.outstanding[input.allocation.id])
                money(
                    "Total funding shortage", captured?.funding?.shortage, identifier: "native.budget.cash.use.shortage"
                )
                Text.shell("Includes all cash reservations in this space.")
                    .font(.footnote).foregroundStyle(Lumen.secondaryInk)
            }
        }
        private func money(_ title: LocalizedStringKey, _ value: Money?, identifier: String = "") -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if let value {
                    Text(verbatim: Localizer(locale: inputLocale).money(value)).monospacedDigit()
                } else {
                    Text.shell("Unavailable")
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier)
        }

        private var periodTerms: some View {
            Group {
                LabeledContent {
                    Text(verbatim: input.budget.category.name).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Category")
                }
                NativePlanningPeriodDate(
                    title: "Start date", day: input.period.definition.dates.start, locale: inputLocale)
                NativePlanningPeriodDate(title: "End date", day: input.period.definition.dates.end, locale: inputLocale)
            }
        }

        private struct Actual {
            let event: LedgerEvent
            let component: EventComponent
        }
        private var evaluation: NativeBudgetEvaluation? {
            guard let read = ledger.financialRead else { return nil }
            return NativeBudgetAnalysis.evaluateIfAvailable(
                input.budget.plan, read: read, cutoff: input.cutoff, rates: rateSession?.value?.activeRates ?? [])
        }
        private var eligibleActuals: [Actual] {
            guard let book = ledger.book, let currency else { return [] }
            var values: [Actual] = []
            for event in book.events where eligible(event) {
                for component in event.components where eligible(component, event: event, currency: currency) {
                    values.append(Actual(event: event, component: component))
                }
            }
            return values
        }
        private func eligible(_ event: LedgerEvent) -> Bool {
            event.metadata.state.isActive && input.period.definition.dates.contains(event.dates.financialDate)
                && event.dates.financialDate <= input.cutoff && !event.content.annotations.excludedFromReports
        }
        private func eligible(_ component: EventComponent, event: LedgerEvent, currency: Currency) -> Bool {
            let purposes: [ComponentPurpose] = [.expense, .fee, .interest]
            guard component.metadata.state.isActive, purposes.contains(component.purpose),
                component.amount.currency == currency
            else { return false }
            return event.content.classifications.contains { split in
                split.component.id == component.id && split.category?.id == input.budget.category.id
                    && split.metadata.state.hasFinancialEffect
            }
        }
        private func actualLabel(_ actual: Actual) -> String {
            let date =
                NativeFinancialDay.display(actual.event.dates.financialDate)?.formatted(
                    .dateTime.locale(inputLocale).year().month().day()) ?? ""
            return hidden ? date : date + " · " + Localizer(locale: inputLocale).money(actual.component.amount)
        }
        private var amount: Money? {
            guard let currency, input.choice != nil else { return nil }
            return LocalizedMoneyInput.amount(amountText, currency: currency, locale: inputLocale)
        }
        private var rawContent: NativePlanningDraftContent? { .cashUse(input, amountText: amountText) }

        private func reviewAgain() async {
            guard let day = NativeFinancialDay.current(referenceDate) else { invalid = true; return }
            guard let book = ledger.book,
                let plan = book.planning.budgets.first(where: { $0.budget.id == input.budget.plan.budget.id }),
                let targetRef = plan.fundingTarget,
                let target = book.planning.targets.first(where: { $0.id == targetRef.id }),
                let categoryRef = plan.rules.first?.selection.categories.first,
                let category = book.catalog.categories.first(where: { $0.id == categoryRef.id }),
                let owner = NativeCashBudgetSource.ifValid(plan: plan, target: target, category: category),
                let period = plan.periods.first(where: { $0.id == input.period.id }),
                let allocation = book.planning.allocations.first(where: { $0.id == input.allocation.id })
            else { invalid = true; return }
            if let submission, !(await submission.reviewAgain()) { return }
            guard await recovery?.discard() == true else { return }
            if plan.budget.definition.currency != currency { amountText = "" }
            actualKey = nil
            input = .init(
                budget: owner, period: period, allocation: allocation, cutoff: day,
                timeZoneIdentifier: TimeZone.current.identifier)
            if isRelease { input.choice = .released(confirmedProtectedRelease: false) }; invalid = false
            if let rawContent {
                let model = NativePlanningDraftSession(ledger: ledger)
                recovery = model
                await model.start(content: rawContent, locale: inputLocale)
            }
        }
        private var clock: Date { NativeFinancialDay.instant(referenceDate) }

        private func save() {
            guard !busy else { return }
            do {
                let model = submission ?? NativeCashBudgetUseSubmission(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, let amount else { invalid = true; return }
                    let review = try NativeCashBudgetUsePreparation.prepare(
                        input, amount: amount, read: read, deviceID: ledger.deviceID, at: clock)
                    guard model.prepare(review) else { invalid = true; return }
                }
                focused = false; invalid = false
                Task {
                    guard let recovery, let review = model.pending else { invalid = true; return }
                    if let rawContent { recovery.updateInput(rawContent) }
                    let staged = await recovery.stage(review.command, expectedBasis: review.expectedBasis, at: clock)
                    guard staged else { invalid = true; return }
                    await model.submit(at: clock)
                    if model.saved { await recovery.finishAccepted() }
                }
            } catch { invalid = true }
        }
    }

#endif
