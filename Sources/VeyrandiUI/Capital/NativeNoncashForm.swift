#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeNoncashRoute: Identifiable {
        let id = UUID()
        let input: NativeNoncashInput
        /// A new position always states a value. An edit of an existing one may leave every valuation as it is.
        let addsValue: Bool
    }

    struct NativeNoncashForm: View {
        let route: NativeNoncashRoute
        let locale: Locale
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @State private var input: NativeNoncashInput
        @State private var valueText = ""
        @State private var currencyCode: String?
        @State private var ownershipText = ""
        @State private var freshnessText: String
        @State private var pending: NativeNoncashPrepared?
        @State private var retained = false
        @State private var busy = false
        @State private var failed = false
        @State private var unknown = false
        @State private var saved = false
        @State private var askDiscard = false
        @FocusState private var focused: Bool

        init(route: NativeNoncashRoute, locale: Locale) {
            self.route = route; self.locale = locale
            _input = State(initialValue: route.input)
            _currencyCode = State(
                initialValue: (route.input.corrects ?? route.input.source?.valuations.last)?.value.currency.code)
            _ownershipText = State(
                initialValue: (route.input.ownership.decimalValue * 100).formatted(
                    .number.locale(locale).precision(.fractionLength(0...4))))
            _freshnessText = State(initialValue: String(route.input.freshnessDays))
        }

        private var value: Money? {
            guard let currencyCode, let currency = try? Currency(code: currencyCode) else { return nil }
            return try? LocalizedMoneyInput.parse(valueText, currency: currency, locale: locale)
        }
        private var ownership: ExactDecimal? {
            guard
                let percent = try? NativeLocalizedDecimalInput.parse(
                    ownershipText, maximumFractionDigits: 4, localeIdentifier: locale.identifier),
                let fraction = try? ExactDecimal("\(percent.decimalValue / 100)"), fraction.isPositive, fraction <= .one
            else { return nil }
            return fraction
        }
        private var ready: Bool {
            guard !input.name.trimmingCharacters(in: .whitespaces).isEmpty, ownership != nil,
                Int(freshnessText) != nil
            else { return false }
            return !route.addsValue
                || (value != nil && !input.valuationSource.trimmingCharacters(in: .whitespaces).isEmpty)
        }

        /// Other rows that may state this same value. The identity of a row is stable for its record.
        private var economicChoices: [(id: String, name: String)] {
            guard let book = ledger.book else { return [] }
            let debts = book.capital.debts.map { ("debt:\($0.debt.id.rawValue)", $0.debt.definition.name) }
            let units = book.units.compactMap { unit -> (String, String)? in
                guard let account = book.accounts.first(where: { $0.id == unit.account.id }) else { return nil }
                return ("unit:\(unit.id.rawValue)", account.name + " · " + unit.currency.code)
            }
            let holdings = book.capital.holdings.compactMap { plan -> (String, String)? in
                guard let asset = book.capital.assets.first(where: { $0.asset.id == plan.position.asset.id }) else {
                    return nil
                }
                return ("holding:\(plan.position.id.rawValue)", asset.asset.definition.name)
            }
            return (units + holdings + debts).map { (id: $0.0, name: $0.1) }
        }

        var body: some View {
            NavigationStack {
                Group {
                    if saved {
                        Form {
                            Text.shell("Saved").accessibilityIdentifier("native.noncash.saved")
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Done")
                            }
                            .accessibilityIdentifier("native.noncash.done")
                        }
                    } else {
                        editor
                    }
                }
                .navigationTitle(title)
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if !saved {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                if pending == nil { dismiss() } else { askDiscard = true }
                            } label: {
                                Text.shell("Cancel")
                            }.disabled(busy || unknown)
                        }
                    }
                }
            }
            // On iPad a page-sized sheet keeps every row readable at large text sizes.
            .presentationSizing(.page)
            .interactiveDismissDisabled(!saved)
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task { await discard() }
                } label: {
                    Text.shell("Discard changes")
                }
            }
        }

        private var title: Text {
            if input.corrects != nil { return Text.shell("Correct valuation") }
            if input.source != nil { return Text.shell("Edit") }
            return input.direction == .asset ? Text.shell("New asset") : Text.shell("New liability")
        }

        private var editor: some View {
            Form {
                if let pending {
                    NativeNoncashFacts(
                        value: pending.owner, locale: locale, corrected: pending.corrected,
                        entered: pending.owner.valuations.first { $0.id == input.valuationID })
                } else {
                    fields
                }
                if failed { Text.shell(unknown ? "Save status is unknown" : "Changes were not saved") }
            }
            .accessibilityIdentifier("native.noncash.form")
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await advance() }
                } label: {
                    Text.shell(retained ? (unknown ? "Check save status" : "Save") : "Review")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(busy || ledger.isSaving || ledger.isLoading || (pending == nil && !ready))
                .accessibilityIdentifier(retained ? "native.noncash.save" : "native.noncash.review")
                .padding().background(.background)
            }
        }

        @ViewBuilder private var fields: some View {
            Section {
                TextField(text: $input.name) { Text.shell("Name") }
                    .accessibilityIdentifier("native.noncash.name")
                labeled("Ownership percent", text: $ownershipText, id: "native.noncash.ownership")
                labeled("Freshness, days", text: $freshnessText, id: "native.noncash.freshness", integer: true)
                Toggle(isOn: $input.included) { Text.shell("Include in net worth") }
                    .accessibilityIdentifier("native.noncash.included")
                Picker(selection: $input.economicIdentity) {
                    Text.shell("None").tag(Optional<String>.none)
                    ForEach(economicChoices, id: \.id) { choice in
                        Text(verbatim: hidden ? Localizer(locale: locale)("Account") : choice.name)
                            .tag(Optional(choice.id))
                    }
                } label: {
                    Text.shell("Same economic position")
                }
                .accessibilityIdentifier("native.noncash.economic")
            }
            if route.addsValue {
                Section {
                    labeled("Valuation", text: $valueText, id: "native.noncash.value.input", secret: true)
                    Picker(selection: $currencyCode) {
                        Text.shell("Choose currency").tag(Optional<String>.none)
                        NativeCurrencyOptions(identifier: "native.noncash.currency")
                    } label: {
                        Text.shell("Currency")
                    }
                    // A pushed list, not a menu: on iPad a menu opens in its own window, and opening it while the
                    // keyboard changes ends the app inside UIKit.
                    .pickerStyle(.navigationLink)
                    .accessibilityIdentifier("native.noncash.currency")
                    DatePicker(
                        selection: date, in: ...(NativeFinancialDay.display(input.cutoff) ?? Date()),
                        displayedComponents: .date
                    ) {
                        Text.shell("Date")
                    }
                    .disabled(input.corrects != nil)
                    .accessibilityIdentifier("native.noncash.date")
                    TextField(text: $input.valuationSource) { Text.shell("Source") }
                        .accessibilityIdentifier("native.noncash.source")
                } header: {
                    Text.shell("Valuation")
                }
            }
            Section {
                TextField(text: $input.note, axis: .vertical) { Text.shell("Note") }
                    .accessibilityIdentifier("native.noncash.note")
            }
        }

        private var date: Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(input.date) ?? Date() },
                set: { if let day = NativeFinancialDay.from($0) { input.date = day } })
        }

    }

    extension NativeNoncashForm {
        private func labeled(
            _ title: LocalizedStringKey, text: Binding<String>, id: String, integer: Bool = false, secret: Bool = false
        ) -> some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { secret && hidden && !focused ? "" : text.wrappedValue }, set: { text.wrappedValue = $0 })
                ) {
                    Text.shell(secret && hidden ? "Amounts are hidden" : "Value")
                }
                .keyboardType(integer ? .numberPad : .decimalPad).multilineTextAlignment(.trailing).focused($focused)
                .accessibilityIdentifier(id).accessibilityLabel(Text.shell(title))
            } label: {
                Text.shell(title)
            }
        }

        private func advance() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading else { return }
            busy = true; defer { busy = false }
            if pending == nil {
                guard ready, let ownership, let freshness = Int(freshnessText), let read = ledger.financialRead else {
                    return
                }
                var reviewed = input
                reviewed.ownership = ownership; reviewed.freshnessDays = freshness
                do {
                    pending = try NativeNoncashPreparation.prepare(
                        reviewed, value: route.addsValue ? value : nil, read: read, deviceID: ledger.deviceID,
                        at: Date())
                    failed = false; focused = false
                } catch {
                    failed = true; return
                }
            }
            guard let pending else { return }
            if !retained {
                retained =
                    await ledger.retainReviewedCommand(
                        pending.command, expectedBasis: pending.expectedBasis, at: pending.preparedAt) != nil
                failed = !retained
                return
            }
            saved = await ledger.commit(pending.command, expectedBasis: pending.expectedBasis, at: Date())
            failed = !saved; unknown = !saved && ledger.failure == .unknownOutcome
            // A review of an older read cannot save. Once the ledger confirms that it did not apply, the fields come
            // back with the input, so the person can review again.
            if !saved, !unknown,
                case .discarded = await ledger.abandonReviewedCommand(
                    operationID: pending.command.identity.operationID,
                    payloadDigest: pending.command.identity.payloadDigest, expectedBasis: pending.expectedBasis)
            {
                self.pending = nil; retained = false
            }
        }

        private func discard() async {
            if let pending {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: pending.command.identity.operationID,
                    payloadDigest: pending.command.identity.payloadDigest, expectedBasis: pending.expectedBasis)
                if case .blocked = outcome { failed = true; unknown = true; return }
                if case .saved = outcome { saved = true; return }
            }
            dismiss()
        }
    }
#endif
