#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAccountCorrectionForm: View {
        @State private var source: NativeAccountCorrectionSource
        let inputLocale: Locale
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var name: String
        @State private var amount: String
        @State private var date: Date
        @State private var expires: Bool
        @State private var expiry: Date
        @State private var funding: Bool
        @State private var action = NativeAccountCorrection()
        @State private var submission: NativeCorrectionSubmission?
        private var command: LedgerCommand? { submission?.pending?.command }
        private var saved: Bool { submission?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }
        @State private var invalid = false
        @State private var discard = false
        @State private var nameDisplay = NativeRetainedNameInput()
        @State private var newlyTyped = false
        @FocusState private var focused: String?

        init(source: NativeAccountCorrectionSource, locale: Locale, now: Date) {
            _source = State(initialValue: source); inputLocale = locale
            _name = State(initialValue: source.account.name)
            _expires = State(initialValue: source.account.expiry != nil)
            _funding = State(initialValue: source.account.inclusion.liquidFunding)
            _expiry = State(initialValue: source.account.expiry.flatMap(NativeFinancialDay.display) ?? now)
            _amount = State(initialValue: LocalizedMoneyInput.text(source.opening.amount, locale: locale))
            _date = State(initialValue: NativeFinancialDay.display(source.opening.date) ?? now)
        }

        var body: some View {
            NavigationStack {
                ScrollViewReader { proxy in
                    LumenForm {
                        if saved {
                            Text.shell("Account saved").accessibilityIdentifier("native.accountCorrection.saved")
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Done")
                            }
                            .buttonStyle(.actionCapsule)
                            .accessibilityIdentifier("native.accountCorrection.done")
                        } else {
                            fields
                            if invalid || failure != nil { recovery }
                            Button {
                                submit()
                            } label: {
                                Text.shell(
                                    submission?.retentionFailed == true
                                        ? "Retry review"
                                        : command == nil || failure == nil ? "Save" : "Retry original save")
                            }
                            .buttonStyle(.actionCapsule)
                            .disabled(busy || (command == nil && parsed == nil))
                            .accessibilityIdentifier("native.accountCorrection.save")
                        }
                    }
                    .onScrollGeometryChange(for: CGSize.self) { geometry in
                        geometry.visibleRect.size
                    } action: { _, _ in
                        if let focused { proxy.scrollTo(focused, anchor: .center) }
                    }
                }
                .lumenSheetTitle("Edit account")
                .toolbar { controls }
            }
            .interactiveDismissDisabled(!saved)
            .onDisappear { Task { await submission?.close() } }
            .onChange(of: focused) { _, _ in
                newlyTyped = false; nameDisplay.reset()
            }
            .onChange(of: hidden) { _, _ in
                focused = nil; nameDisplay.reset()
            }
            .confirmationDialog(Text.shell("Discard account changes?"), isPresented: $discard) {
                Button(role: .destructive) {
                    Task { if await submission?.reviewAgain() != false { dismiss() } }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }

        private var fields: some View {
            Section {
                TextField(text: nameText) { Text.shell("Account name").foregroundStyle(Lumen.secondaryInk) }
                    .focused($focused, equals: "name").id("name")
                LabeledContent {
                    Text.shell(LocalizedStringKey(source.account.type.rawValue.capitalized)).foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Account type")
                }
                Text.shell("An account with financial history keeps its type.").font(Font.allo(.footnote))
                LabeledContent {
                    Text(verbatim: source.opening.amount.currency.code).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Currency")
                }
                TextField(
                    text: amountBinding,
                    prompt: openingMasked ? Text(verbatim: "••••").foregroundStyle(Lumen.secondaryInk) : nil
                ) {
                    Text.shell("Opening balance").foregroundStyle(Lumen.secondaryInk)
                }
                .fieldKeyboard(.numbersAndPunctuation).focused($focused, equals: "amount")
                .accessibilityLabel(Text.shell("Opening balance"))
                .accessibilityIdentifier("native.accountCorrection.opening")
                .id("amount")
                DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Balance date") }
                Toggle(isOn: $expires) { Text.shell("Expires") }
                    .accessibilityIdentifier("native.accountCorrection.expires")
                if expires {
                    DatePicker(selection: $expiry, displayedComponents: .date) { Text.shell("Expiry date") }
                        .accessibilityIdentifier("native.accountCorrection.expiry")
                }
                if source.account.type != .credit && source.account.type != .investment {
                    Toggle(isOn: $funding) { Text.shell("Set aside for plans from this account") }
                        .accessibilityIdentifier("native.accountCorrection.funding")
                }
            }
            .disabled(busy || command != nil)
        }

        private var recovery: some View {
            Section {
                Text.shell(
                    failure == .unknownOutcome
                        ? "The save outcome is unknown. Retry the original command or check its outcome."
                        : "Check the account fields and the current data. Your entries remain available.")
                if command != nil, failure != .unknownOutcome {
                    Button {
                        Task { await reviewSource() }
                    } label: {
                        Text.shell("Review changes")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
        }

        private func reviewSource() async {
            guard !busy, failure != .unknownOutcome, await submission?.reviewAgain() != false else { return }
            await ledger.load()
            guard ledger.failure == nil, let read = ledger.financialRead,
                read.basis.principal == source.read.basis.principal,
                read.basis.storeID == source.read.basis.storeID,
                read.basis.accessRevision == source.read.basis.accessRevision,
                let account = read.ledger.accounts.first(where: { $0.id == source.account.id }),
                let opening = read.ledger.openings.first(where: { $0.id == source.opening.id }),
                opening.amount.currency == source.opening.amount.currency
            else { invalid = true; return }
            source = .init(account: account, opening: opening, read: read)
            nameDisplay.reset()
            action = NativeAccountCorrection(); invalid = false
        }

        private func submit() {
            guard !busy, !ledger.isSaving, !ledger.isLoading else { return }
            Task {
                do {
                    let model = submission ?? NativeCorrectionSubmission(ledger: ledger)
                    submission = model
                    if model.pending == nil {
                        guard let opening = parsed, let day = NativeFinancialDay.from(date) else {
                            invalid = true; return
                        }
                        let instant = ledger.now()
                        let command = try action.prepare(
                            source: source,
                            terms: .init(
                                name: name, type: source.account.type, opening: opening, date: day,
                                expiry: expires ? NativeFinancialDay.from(expiry) : nil, liquidFunding: funding),
                            deviceID: ledger.deviceID, at: instant)
                        guard await model.prepare(command, source: source.read, at: instant) else { return }
                    } else if model.retentionFailed {
                        _ = await model.retryRetention(); return
                    }
                    invalid = false
                    await model.submit(at: ledger.now())
                } catch { invalid = true }
            }
        }
    }

    extension NativeAccountCorrectionForm {
        @ToolbarContentBuilder private var controls: some ToolbarContent {
            if !saved {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        discard = true
                    } label: {
                        Text.shell("Cancel")
                    }
                    .disabled(submission?.canClose == false)
                }
                if focused != nil {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            focused = nil
                        } label: {
                            Text.shell("Done")
                        }
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        .accessibilityIdentifier("native.accountCorrection.inputDone")
                    }
                }
            }
        }

        private var nameText: Binding<String> {
            Binding(
                get: { nameDisplay.text(name, hidden: hidden, focused: focused == "name") },
                set: { value in
                    guard
                        let replacement = nameDisplay.replace(value, hidden: hidden, focused: focused == "name")
                    else { return }
                    name = replacement
                })
        }

        private var openingMasked: Bool { hidden && !(focused == "amount" && newlyTyped) }

        private var amountBinding: Binding<String> {
            .init(
                get: { openingMasked ? "" : amount },
                set: { value in
                    if hidden { newlyTyped = true }
                    amount = value
                })
        }

        private var parsed: Money? {
            LocalizedMoneyInput.money(amount, currency: source.opening.amount.currency, locale: inputLocale)
        }
    }
#endif
