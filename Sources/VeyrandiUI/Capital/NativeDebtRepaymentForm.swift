#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeDebtRepaymentForm: View {
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.dismiss) var dismiss
        @Environment(\.amountsHidden) var hidden
        @Environment(\.nativePalette) var palette
        let locale: Locale
        @State var input: NativeDebtRepaymentInput
        @State var principal = ""
        @State var interest = "0"
        @State var fees = "0"
        @State var prepared: NativeDebtRepaymentPrepared?
        @State var capturedAt: Date?
        @State var capturedRead: FinancialEngineRead?
        @State var confirmed = false
        @State var busy = false
        @State var saved = false
        @State var failed = false
        @State var unknown = false
        @State var askDiscard = false
        @State var openingDate: FinancialDate
        @State var moreDetails = false
        @State var typed: Set<String> = []
        @FocusState var focused: String?

        init(input: NativeDebtRepaymentInput, locale: Locale) {
            self.locale = locale; _input = State(initialValue: input)
            _openingDate = State(initialValue: input.date)
        }
        var body: some View {
            NavigationStack {
                Group {
                    if saved {
                        LumenForm {
                            Text.shell("Repayment saved").accessibilityIdentifier("native.debt.payment.saved")
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Done")
                            }
                            .buttonStyle(.actionCapsule)
                            .accessibilityIdentifier("native.debt.payment.done")
                        }
                    } else {
                        editor
                    }
                }
                .navigationTitle(Text.shell("Record repayment")).toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if !saved {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                if changed { askDiscard = true } else { dismiss() }
                            } label: {
                                Text.shell("Cancel")
                            }.disabled(busy || unknown)
                        }
                        if focused != nil {
                            ToolbarItem(placement: .confirmationAction) {
                                Button {
                                    focused = nil
                                } label: {
                                    Text.shell("Done")
                                }
                                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                                .accessibilityIdentifier("native.debt.payment.inputDone")
                            }
                        }
                    }
                }
            }
            .interactiveDismissDisabled(!saved && (changed || busy || unknown))
            .onAppear { if input.unit == nil, availableUnits.count == 1 { input.unit = reference(availableUnits[0]) } }
            .onChange(of: hidden) { _, _ in
                focused = nil; typed.removeAll()
            }
            .onChange(of: focused) { old, _ in if let old { typed.remove(old) } }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task { await discard(close: true) }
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
                if let prepared {
                    review(prepared)
                    confirmation(prepared)
                } else {
                    fields
                }
                if failed {
                    Text.shell(unknown ? "Save status is unknown" : "Changes were not saved")
                    if !unknown {
                        Button {
                            Task { await discard(close: false) }
                        } label: {
                            Text.shell("Review again")
                        }
                        .buttonStyle(.actionCapsule)
                    }
                }
            }
            .accessibilityIdentifier("native.debt.payment.form")
            .safeAreaBar(edge: .bottom) {
                Button {
                    Task { await advance() }
                } label: {
                    Text.shell(unknown ? "Check save status" : prepared == nil ? "Review repayment" : "Save repayment")
                        .font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(
                    busy || ledger.isSaving || ledger.isLoading
                        || (prepared == nil && (input.unit == nil || parsed == nil))
                        || !confirmationPermitsSave
                )
                .accessibilityIdentifier(prepared == nil ? "native.debt.payment.review" : "native.debt.payment.save")
                .padding()
            }
        }
        var fields: some View {
            Section {
                Picker(selection: unit) {
                    Text.shell("Choose account").tag(Optional<String>.none)
                    ForEach(availableUnits, id: \.id) { value in
                        Text(verbatim: accountName(value)).tag(Optional(value.id.rawValue.uuidString))
                    }
                } label: {
                    Text.shell("Account")
                }
                .accessibilityIdentifier("native.debt.payment.account")
                NativeDebtAmountRow(
                    "Left to repay", exact: remaining?.principal, id: "native.debt.payment.remaining")
                if chargesInterest {
                    NativeDebtAmountRow(
                        "Accrued interest", exact: remaining?.interest, id: "native.debt.payment.accrued")
                }
                amount("Repayment", text: $principal, id: "native.debt.payment.principal")
                DatePicker(selection: date, displayedComponents: .date) { Text.shell("Date") }
                if chargesInterest {
                    interestAndFee
                } else {
                    DisclosureGroup(isExpanded: $moreDetails) {
                        interestAndFee
                    } label: {
                        Text.shell("More details").accessibilityIdentifier("native.debt.payment.moreDetails")
                    }
                }
            } footer: {
                Text.shell("The app only records this repayment. It does not send money.").font(Font.allo(.footnote))
                    .foregroundStyle(Lumen.secondaryInk)
            }
            .disabled(busy)
        }
        func amount(_ title: LocalizedStringKey, text: Binding<String>, id: String) -> some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { !hidden || (focused == id && typed.contains(id)) ? text.wrappedValue : "" },
                        set: { value in
                            guard !hidden || focused == id else { return }; text.wrappedValue = value; typed.insert(id)
                        }
                    )
                ) { NativeDebtFieldPrompt(hidden: hidden) }
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing).foregroundStyle(Color.primary)
                .accessibilityLabel(Text.shell(title)).focused($focused, equals: id).accessibilityIdentifier(id)
            } label: {
                Text.shell(title)
            }
        }
    }

    extension NativeDebtRepaymentForm {
        @ViewBuilder var interestAndFee: some View {
            amount("Interest", text: $interest, id: "native.debt.payment.interest")
            amount("Fee", text: $fees, id: "native.debt.payment.fees")
        }
        var chargesInterest: Bool {
            input.source.policy.accrual == .datedTerms
        }
        var remaining: DebtPosition? {
            guard let read = ledger.financialRead else { return nil }
            return NativeDebtPositionRead.value(for: input.source, read: read, cutoff: openingDate)
        }
        var changed: Bool {
            prepared != nil || !principal.isEmpty || interest != "0" || fees != "0" || input.date != openingDate
                || (input.unit != nil && availableUnits.count != 1)
        }
        func reference(_ unit: AccountUnit) -> ScopedReference<AccountUnit> {
            .init(spaceID: unit.metadata.spaceID, id: unit.id)
        }
        var unit: Binding<String?> {
            .init(
                get: { input.unit?.id.rawValue.uuidString },
                set: { value in
                    input.unit = value.flatMap(UUID.init(uuidString:)).map {
                        ScopedReference(spaceID: input.source.debt.metadata.spaceID, id: EntityID<AccountUnit>($0))
                    }
                })
        }
        var availableUnits: [AccountUnit] {
            ledger.book?.units.filter { unit in
                unit.currency == input.source.debt.definition.principal.currency && unit.metadata.state.isActive
                    && ledger.book?.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
                        == true
            } ?? []
        }
        func accountName(_ unit: AccountUnit) -> String {
            guard let book = capturedRead?.ledger ?? ledger.book else {
                return Localizer(locale: locale)("Unavailable")
            }
            return
                (NativeAccountUnitLabel.textIfInBook(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }
        var date: Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(input.date) ?? ledger.now() },
                set: {
                    if let day = NativeFinancialDay.from($0) { input.date = day }
                })
        }
        var parsed: (Money, Money, Money)? {
            let currency = input.source.debt.definition.principal.currency
            guard let first = LocalizedMoneyInput.money(principal, currency: currency, locale: locale),
                let second = LocalizedMoneyInput.money(interest, currency: currency, locale: locale),
                let last = LocalizedMoneyInput.money(fees, currency: currency, locale: locale)
            else { return nil }
            return (first, second, last)
        }
    }
#endif
