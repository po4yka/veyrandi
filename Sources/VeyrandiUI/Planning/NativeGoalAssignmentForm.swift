#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeGoalAssignmentForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeGoalAssignmentInput
        @State private var amountText = ""
        @State private var sourceKey: String?
        @State private var submission: NativeGoalAssignmentSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @State private var typedAmount = false
        @FocusState private var focused: Bool
        private let inputLocale: Locale
        private var saved: Bool { submission?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true }
        private var prepared: NativeGoalAssignmentPrepared? { submission?.pending }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }
        private var currency: Currency? { input.goal.target.definition.target?.currency }

        init(input: NativeGoalAssignmentInput, locale: Locale) {
            _input = State(initialValue: input); inputLocale = locale
        }

        var body: some View {
            NavigationStack {
                Group { if saved { completion } else { editor } }
                    .navigationTitle(Text.shell("Assign cash"))
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        if !saved {
                            ToolbarItem(placement: .cancellationAction) {
                                Button {
                                    askDiscard = true
                                } label: {
                                    Text.shell("Cancel")
                                }
                                .disabled(busy || failure == .unknownOutcome)
                            }
                            ToolbarItemGroup(placement: .keyboard) {
                                Spacer()
                                Button {
                                    focused = false
                                } label: {
                                    Text.shell("Done")
                                }
                                .accessibilityIdentifier("native.goal.assignment.inputDone")
                            }
                        }
                    }
            }
            .interactiveDismissDisabled(!saved)
            .onChange(of: focused) { _, _ in typedAmount = false }
            .onChange(of: hidden) { _, _ in
                focused = false; typedAmount = false
            }
            .onChange(of: sourceKey) { _, key in
                focused = false
                if key == "pool" {
                    input.source = .pool
                } else if let key, let id = UUID(uuidString: key) {
                    input.source = .accountUnit(.init(spaceID: input.goal.goal.metadata.spaceID, id: .init(id)))
                } else {
                    input.source = nil
                }
            }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    dismiss()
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
            Form {
                Section {
                    Text(verbatim: shell.space.name)
                    Text(verbatim: input.goal.target.name)
                    LabeledContent {
                        Text(verbatim: currency?.code ?? "")
                    } label: {
                        Text.shell("Currency")
                    }
                    sourcePicker
                    LabeledContent {
                        Text(verbatim: inputLocale.decimalSeparator ?? ".")
                    } label: {
                        Text.shell("Decimal separator")
                    }
                    amountField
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
                        Text(verbatim: input.timeZoneIdentifier)
                    } label: {
                        Text.shell("Financial timezone")
                    }
                    Text.shell("Assignments reserve received cash without moving it.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.disabled(busy || prepared != nil)
                if invalid || failure != nil { failureSection }
            }
            .accessibilityIdentifier("native.goal.assignment.form")
            .safeAreaInset(edge: .bottom) {
                Button {
                    save()
                } label: {
                    Text.shell(prepared == nil ? "Save" : "Retry original save")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(busy || ledger.isSaving || ledger.isLoading || (prepared == nil && amount == nil))
                .accessibilityIdentifier("native.goal.assignment.save").padding().background(.background)
            }
        }

        private var sourcePicker: some View {
            Picker(selection: $sourceKey) {
                Text.shell("Choose funding source").tag(Optional<String>.none)
                Text.shell("Unassigned pool").tag(Optional("pool"))
                    .accessibilityIdentifier("native.goal.assignment.source.pool")
                ForEach(eligibleUnits, id: \.id) { unit in
                    Text(verbatim: accountName(unit) + " · " + unit.currency.code)
                        .tag(Optional(unit.id.rawValue.uuidString))
                        .accessibilityIdentifier("native.goal.assignment.source." + unit.id.rawValue.uuidString)
                }
            } label: {
                Text.shell("Funding source")
            }
            .accessibilityIdentifier("native.goal.assignment.source")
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
                ) { Text.shell("Assignment amount") }
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                .focused($focused).accessibilityIdentifier("native.goal.assignment.amount")
            } label: {
                Text.shell("Assignment amount")
            }
        }

        private var failureSection: some View {
            Section {
                Text.shell(
                    failure == .unknownOutcome
                        ? "The save outcome is unknown. Retry the original command or check its outcome."
                        : "Check the cash assignment and current backing. Your entries remain available.")
                if prepared != nil || invalid, failure != .unknownOutcome {
                    Button {
                        reviewAgain()
                    } label: {
                        Text.shell("Review changes")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
            .accessibilityIdentifier("native.goal.assignment.failure")
        }

        private var completion: some View {
            Form {
                Section { Text.shell("Cash assigned").accessibilityIdentifier("native.goal.assignment.saved") }
                Section {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }
                    .accessibilityIdentifier("native.goal.assignment.done")
                }
            }
        }

    }

    extension NativeGoalAssignmentForm {
        private var eligibleUnits: [AccountUnit] {
            guard let book = ledger.book else { return [] }
            return book.units.filter { unit in
                unit.metadata.state.isActive && unit.currency == currency
                    && book.accounts.contains {
                        $0.id == unit.account.id && $0.metadata.state.isActive && $0.inclusion.liquidFunding
                    }
            }
        }
        private func accountName(_ unit: AccountUnit) -> String {
            ledger.book?.accounts.first(where: { $0.id == unit.account.id })?.name ?? ""
        }
        private var amount: Money? {
            guard let currency, input.source != nil else { return nil }
            return try? LocalizedMoneyInput.parse(amountText, currency: currency, locale: inputLocale)
        }
        private func reviewAgain() {
            guard submission == nil || submission?.reviewAgain() == true,
                let day = NativeFinancialDay.current()
            else { return }
            let source = input.source
            input = .init(goal: input.goal, cutoff: day, timeZoneIdentifier: TimeZone.current.identifier)
            input.source = source; invalid = false
        }
        private func save() {
            guard !busy else { return }
            do {
                let model = submission ?? NativeGoalAssignmentSubmission(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, let amount else { invalid = true; return }
                    let review = try NativeGoalAssignmentPreparation.prepare(
                        input, amount: amount, read: read, deviceID: ledger.deviceID, at: Date())
                    guard model.prepare(review) else { invalid = true; return }
                }
                focused = false; invalid = false
                Task { await model.submit(at: Date()) }
            } catch { invalid = true }
        }
    }

    struct GoalAssignmentRoute: Identifiable {
        let input: NativeGoalAssignmentInput
        var id: UUID { input.operationID }
    }
#endif
