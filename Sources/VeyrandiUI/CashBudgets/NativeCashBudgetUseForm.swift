#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCashBudgetUseForm: View {
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(ShellState.self) var shell
        @Environment(\.dismiss) var dismiss
        @Environment(NativeBudgetUndoNotice.self) var notice: NativeBudgetUndoNotice?
        @Environment(\.nativePalette) var palette
        @Environment(\.amountsHidden) var hidden
        @Environment(\.locale) var displayLocale
        @Environment(\.nativeCurrencySession) var rateSession
        @State var input: NativeCashBudgetUseInput
        @State var amountText = ""
        @State var actualKey: String?
        @State var submission: NativePlanningSubmission<NativeCashBudgetUsePrepared>?
        @State var invalid = false
        @State var askDiscard = false
        @State var typedAmount = false
        @FocusState var focused: Bool
        @State var recovery: NativePlanningDraftSession?
        let restoring: NativePlanningDraft?
        let inputLocale: Locale
        let isRelease: Bool
        var saved: Bool { submission?.saved == true || recovery?.saved == true }
        var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        var prepared: NativeCashBudgetUsePrepared? { submission?.pending }
        var failure: NativeLedgerSession.Failure? { submission?.failure }
        var currency: Currency? { input.budget.plan.budget.definition.currency }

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

        var editor: some View {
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

        var amountField: some View {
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
        var fundingSource: some View {
            LabeledContent {
                NativeFundingSourceLabel(source: input.allocation.assignment.source, book: ledger.book)
            } label: {
                Text.shell("Funding source")
            }
        }
        @ViewBuilder var useChoice: some View {
            if isRelease {
                if input.allocation.assignment.protected { protectedConfirmation }
            } else {
                actualPicker
                if eligibleActuals.isEmpty { Text.shell("No matching records").foregroundStyle(Lumen.secondaryInk) }
            }
        }
        var protectedConfirmation: some View {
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
        var actualPicker: some View {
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
        var outstanding: some View {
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
        func money(_ title: LocalizedStringKey, _ value: Money?, identifier: String = "") -> some View {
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

        var periodTerms: some View {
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

        var amount: Money? {
            guard let currency, input.choice != nil else { return nil }
            return LocalizedMoneyInput.money(amountText, currency: currency, locale: inputLocale)
        }
        var rawContent: NativePlanningDraftContent? { .cashUse(input, amountText: amountText) }

        func reviewAgain() async {
            guard let day = ledger.financialDay(referenceDate) else { invalid = true; return }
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
        var clock: Date { ledger.instant(referenceDate) }

        func save() {
            guard !busy else { return }
            do {
                let model = submission ?? NativePlanningSubmission<NativeCashBudgetUsePrepared>(ledger: ledger)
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
