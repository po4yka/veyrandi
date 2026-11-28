#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetCoverForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(NativeBudgetUndoNotice.self) private var notice: NativeBudgetUndoNotice?
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeBudgetCoverInput
        @State private var source: EntityID<BudgetRule>?
        @State private var amountText: String
        @State private var invalid = false
        @State private var prepared: NativeBudgetCoverPrepared?
        @State private var submission: NativeBudgetSubmission?
        @FocusState private var amountFocused: Bool
        private let today: FinancialDate

        init(input: NativeBudgetCoverInput, suggested: Money?, today: FinancialDate, locale: Locale) {
            _input = State(initialValue: input); self.today = today
            _amountText = State(
                initialValue: suggested.map { LocalizedMoneyInput.text($0, locale: locale) } ?? "")
        }

        var body: some View {
            NavigationStack {
                Group {
                    if let prepared {
                        preview(prepared)
                    } else {
                        form
                    }
                }
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            close()
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(busy || submission?.failure == .unknownOutcome)
                    }
                }
            }
            .interactiveDismissDisabled(busy || submission?.failure == .unknownOutcome)
            .onChange(of: hidden) { _, isHidden in
                if isHidden, !busy, submission?.failure != .unknownOutcome { close() }
            }
            .onChange(of: targetGone) { _, gone in
                if gone, !busy, submission?.failure != .unknownOutcome { close() }
            }
            .onAppear {
                if targetGone { dismiss() }
            }
            .onChange(of: source) { _, _ in invalid = false }
            .onChange(of: amountText) { _, _ in invalid = false }
        }

        private var busy: Bool { submission?.isSubmitting == true }

        private var targetGone: Bool { ledger.financialRead != nil && target == nil }

        private static let invalidText: String.LocalizationValue =
            "Select a source envelope and use a positive amount within the source envelope available limit."

        private var context: (plan: BudgetPlan, period: BudgetPeriod, read: FinancialEngineRead)? {
            guard let read = ledger.financialRead,
                let plan = read.ledger.planning.budgets.first(where: { $0.budget.id == input.budgetID }),
                plan.budget.metadata.state.isActive,
                let period = plan.periods.first(where: { $0.id == input.periodID })
            else { return nil }
            return (plan, period, read)
        }

        private var target: NativeBudgetEnvelopeFigures? {
            guard let context else { return nil }
            do {
                return try NativeBudgetEnvelopeAnalysis.envelopes(
                    context.plan, period: context.period, read: context.read, cutoff: today,
                    rates: currency?.value?.activeRates ?? []
                ).first { $0.ruleID == input.destination }
            } catch {
                NativeFailureLog.record("budget cover target", error)
                return nil
            }
        }

        private var donors: [NativeBudgetEnvelopeFigures] {
            guard let context else { return [] }
            do {
                return try NativeBudgetCoverPreparation.donors(
                    context.plan, period: context.period, destination: input.destination, read: context.read,
                    cutoff: today, rates: currency?.value?.activeRates ?? [])
            } catch {
                NativeFailureLog.record("budget cover donors", error)
                return []
            }
        }

        @ViewBuilder private var form: some View {
            let donors = donors
            let name = target?.name ?? ""
            LumenForm {
                Section {
                    Text.shell(
                        "Preview a budget limit move to \(name). Ledger records and account balances stay the same.")
                    if invalid || donors.isEmpty {
                        Text.shell(
                            """
                            Select a source envelope and use a positive amount within the source envelope available \
                            limit.
                            """
                        )
                        .foregroundStyle(Color("OverviewNegative", bundle: .module))
                        .accessibilityIdentifier("native.budget.cover.error")
                    }
                }
                Section {
                    Picker(selection: $source) {
                        Text.shell("Select a source envelope").tag(EntityID<BudgetRule>?.none)
                        ForEach(donors, id: \.ruleID) { donor in
                            Text(verbatim: option(donor)).tag(Optional(donor.ruleID))
                        }
                    } label: {
                        Text.shell("From envelope")
                    }
                    .accessibilityIdentifier("native.budget.cover.source")
                    LabeledContent {
                        TextField(text: $amountText) { amountLabel.foregroundStyle(Lumen.secondaryInk) }
                            .keyboardType(.numbersAndPunctuation).autocorrectionDisabled()
                            .multilineTextAlignment(.trailing).focused($amountFocused)
                            .accessibilityIdentifier("native.budget.cover.amount")
                    } label: {
                        amountLabel
                    }
                }
            }
            .navigationTitle(Text.shell("Cover \(name)"))
            .safeAreaInset(edge: .bottom) {
                Button(action: review) {
                    Text.shell("Review limits").frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(donors.isEmpty || ledger.financialRead == nil)
                .accessibilityIdentifier("native.budget.cover.review")
                .padding(.horizontal, 16).padding(.bottom, 8)
            }
        }

    }

    extension NativeBudgetCoverForm {
        private var amountLabel: Text {
            let code = context?.plan.budget.definition.currency.code ?? ""
            return code.isEmpty ? Text.shell("Amount") : Text.shell("Amount · \(code)")
        }

        private func option(_ donor: NativeBudgetEnvelopeFigures) -> String {
            let localizer = Localizer(locale: locale)
            return localizer("\(donor.name) · \(donor.available.map { localizer.money($0) } ?? "") available")
        }

        private func review() {
            amountFocused = false
            guard let context, let source,
                let amount = LocalizedMoneyInput.money(
                    amountText, currency: context.plan.budget.definition.currency, locale: locale),
                amount.isPositive,
                let value = prepare(source: source, amount: amount, read: context.read)
            else {
                invalid = true
                AccessibilityNotification.Announcement(Localizer(locale: locale)(Self.invalidText)).post()
                return
            }
            invalid = false; prepared = value
        }

        private func prepare(
            source: EntityID<BudgetRule>, amount: Money, read: FinancialEngineRead
        ) -> NativeBudgetCoverPrepared? {
            do {
                return try NativeBudgetCoverPreparation.prepare(
                    input, source: source, amount: amount, read: read, deviceID: ledger.deviceID, at: Date(),
                    cutoff: today, rates: currency?.value?.activeRates ?? [])
            } catch {
                NativeFailureLog.record("budget cover prepare", error)
                return nil
            }
        }

        private func preview(_ value: NativeBudgetCoverPrepared) -> some View {
            NativeBudgetCoverPreview(
                amount: value.amount, source: value.source.name, destination: value.destination.name,
                sourceBefore: value.source.capacity, sourceAfter: value.sourceAfter,
                destinationBefore: value.destination.capacity, destinationAfter: value.destinationAfter,
                total: value.total
            )
            .navigationTitle(Text.shell("Budget limit preview"))
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 8) {
                    if let failure = submission?.failure { failureNote(failure) }
                    Button {
                        Task { await confirm(value) }
                    } label: {
                        Text.shell(
                            "Move \(Localizer(locale: locale).money(value.amount))"
                        ).frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(busy || ledger.isSaving || ledger.isLoading || submission?.failure != nil)
                    .accessibilityIdentifier("native.budget.cover.confirm")
                }
                .padding(.horizontal, 16).padding(.bottom, 8)
            }
        }

        private func failureNote(_ failure: NativeLedgerSession.Failure) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell(failure == .conflict ? "Review changed" : "Could not save").font(.headline)
                Text.shell(
                    failure == .unknownOutcome
                        ? "The save outcome is unknown. Retry the original command or check its outcome."
                        : "Your entry is kept. Nothing was changed.")
                Button {
                    Task { await retry() }
                } label: {
                    Text.shell("Retry").frame(minHeight: 44)
                }
                .disabled(busy)
                .accessibilityIdentifier("native.budget.cover.retry")
                if failure == .unknownOutcome {
                    Button {
                        Task { await reviewAgain() }
                    } label: {
                        Text.shell("Check save status").frame(minHeight: 44)
                    }
                    .disabled(busy)
                    .accessibilityIdentifier("native.budget.cover.status")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.budget.cover.failure")
        }

        private func close() {
            guard let model = submission, model.pending != nil, !model.saved else { dismiss(); return }
            Task {
                await model.reviewAgain()
                guard model.failure != .unknownOutcome else { return }
                if model.saved { notice?.post(.allocationChanged) }
                dismiss()
            }
        }

        private func confirm(_ value: NativeBudgetCoverPrepared) async {
            let model = submission ?? NativeBudgetSubmission(ledger: ledger)
            guard model.prepare(value.prepared) else { return }
            submission = model
            await model.submit(at: Date())
            guard model.saved else { return }
            notice?.post(.allocationChanged)
            dismiss()
        }

        private func retry() async {
            guard let model = submission else { return }
            if model.failure == .conflict {
                await reviewAgain()
                return
            }
            await model.submit(at: Date())
            if model.saved { notice?.post(.allocationChanged); dismiss() }
        }

        private func reviewAgain() async {
            guard let model = submission else { return }
            guard await model.reviewAgain() else {
                if model.saved { notice?.post(.allocationChanged); dismiss() }
                return
            }
            submission = nil; prepared = nil
            input = .init(
                spaceID: input.spaceID, budgetID: input.budgetID, periodID: input.periodID,
                destination: input.destination, operationID: UUID(), moveID: .init())
        }
    }

    struct NativeBudgetCoverPreview: View {
        let amount: Money
        let source: String
        let destination: String
        let sourceBefore: Money
        let sourceAfter: Money
        let destinationBefore: Money
        let destinationAfter: Money
        let total: Money
        @Environment(\.locale) private var locale

        var body: some View {
            let localizer = Localizer(locale: locale)
            LumenForm {
                Section {
                    Text.shell("Move \(localizer.money(amount)) from \(source) to \(destination).")
                        .accessibilityIdentifier("native.budget.cover.move")
                    limit(source, localizer.money(sourceBefore), localizer.money(sourceAfter))
                        .accessibilityIdentifier("native.budget.cover.sourceLimit")
                    limit(destination, localizer.money(destinationBefore), localizer.money(destinationAfter))
                        .accessibilityIdentifier("native.budget.cover.destinationLimit")
                    Text.shell(
                        """
                        Total budget limit stays \(localizer.money(total)). No ledger record or account balance \
                        changes.
                        """
                    )
                    .accessibilityIdentifier("native.budget.cover.total")
                }
                Section {
                    Text.shell("Nothing was saved. Confirm to change this period only.")
                        .foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        private func limit(_ name: String, _ before: String, _ after: String) -> some View {
            Text.shell("\(name) limit: \(before) → \(after)").monospacedDigit()
        }
    }
#endif
