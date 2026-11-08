#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeInvestmentActionRoute: Identifiable {
        enum Kind { case split, correction, distribution }
        let id = UUID()
        let kind: Kind
        let input: NativeInvestmentActionInput
    }

    /// One reviewed stock split, quantity correction or distribution. A retry reuses the identity of its review.
    struct NativeInvestmentActionForm: View {
        enum Refusal { case endlessRatio, noChange, laterHistory, nothingHeld, precision, unavailable }
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let route: NativeInvestmentActionRoute
        let locale: Locale
        @State private var input: NativeInvestmentActionInput
        @State private var first = ""
        @State private var second = "1"
        @State private var unit: ScopedReference<AccountUnit>?
        @State private var pending: NativeInvestmentActionPrepared?
        @State private var retained = false
        @State private var refusal: Refusal?
        @State private var busy = false
        @State private var saved = false
        @State private var failed = false
        @State private var unknown = false
        @State private var askDiscard = false
        @FocusState private var focused: Bool

        init(route: NativeInvestmentActionRoute, locale: Locale) {
            self.route = route; self.locale = locale; _input = State(initialValue: route.input)
            if route.kind == .correction { _second = State(initialValue: "") }
        }

        private var title: LocalizedStringKey {
            switch route.kind {
            case .split: "Stock split"
            case .correction: "Correct quantity"
            case .distribution: "Record distribution"
            }
        }
        private var currency: Currency { input.source.costCurrency }
        private var precision: Int {
            ledger.book?.capital.assets.first { $0.asset.id == input.source.position.asset.id }?.asset.definition
                .quantityPrecision ?? 0
        }

        var body: some View {
            NavigationStack {
                Group {
                    if saved { completion } else { editor }
                }
                .navigationTitle(Text.shell(title)).toolbarTitleDisplayMode(.inline)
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
                    Task { await discard(close: true) }
                } label: {
                    Text.shell("Discard changes")
                }
            }
        }

        private var editor: some View {
            Form {
                if let pending {
                    NativeInvestmentActionFacts(value: pending, locale: locale)
                } else {
                    fields
                }
                messages
            }
            .accessibilityIdentifier("native.investment.action.form")
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await advance() }
                } label: {
                    Text.shell(retained ? (unknown ? "Check save status" : "Save") : "Review")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(busy || ledger.isSaving || ledger.isLoading || (pending == nil && kind == nil))
                .accessibilityIdentifier(retained ? "native.investment.action.save" : "native.investment.action.review")
                .padding().background(.background)
            }
        }

        @ViewBuilder private var fields: some View {
            Section {
                switch route.kind {
                case .split:
                    field("New units", text: $first, id: "native.investment.action.numerator")
                    field("Old units", text: $second, id: "native.investment.action.denominator")
                case .correction:
                    field("Corrected quantity", text: $first, id: "native.investment.action.quantity")
                    field(
                        "Basis of added units", text: $second, id: "native.investment.action.addedCost", optional: true)
                case .distribution:
                    field("Distribution amount", text: $first, id: "native.investment.action.amount")
                    Text(verbatim: currency.code)
                    Picker(selection: unitID) {
                        Text.shell("Choose account").tag(Optional<UUID>.none)
                        ForEach(units, id: \.id) { value in
                            Text(verbatim: accountName(value)).tag(Optional(value.id.rawValue))
                        }
                    } label: {
                        Text.shell("Account")
                    }
                    .accessibilityIdentifier("native.investment.action.account")
                }
                DatePicker(selection: date, in: dateRange, displayedComponents: .date) { Text.shell("Date") }
                    .accessibilityIdentifier("native.investment.action.date")
            }
            .disabled(busy)
            if route.kind != .distribution {
                Section {
                    TextField(text: $input.reason, axis: .vertical) { Text.shell("Correction reason") }
                        .onChange(of: input.reason) { _, value in
                            if value.count > 200 { input.reason = String(value.prefix(200)) }
                        }
                        .accessibilityIdentifier("native.investment.action.reason")
                } header: {
                    Text.shell("Correction reason")
                }
            }
        }

        private func field(
            _ title: LocalizedStringKey, text: Binding<String>, id: String, optional: Bool = false
        ) -> some View {
            LabeledContent {
                TextField(
                    text: Binding(get: { hidden && !focused ? "" : text.wrappedValue }, set: { text.wrappedValue = $0 })
                ) {
                    Text.shell(hidden ? "Amounts are hidden" : optional ? "Optional" : "Value")
                }
                .keyboardType(.decimalPad).focused($focused).multilineTextAlignment(.trailing)
                .accessibilityIdentifier(id).accessibilityLabel(Text.shell(title))
            } label: {
                Text.shell(title)
            }
        }

        @ViewBuilder private var messages: some View {
            switch refusal {
            case .endlessRatio: Text.shell("This ratio has no exact decimal. Correct the quantity instead.")
            case .noChange: Text.shell("The holding already has this quantity.")
            case .laterHistory: Text.shell("Reverse later trades first.")
            case .nothingHeld: Text.shell("Nothing was held on this date.")
            case .precision: Text.shell("The result exceeds the quantity precision of this asset.")
            case .unavailable: Text.shell("Unavailable")
            case nil: EmptyView()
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

        private var completion: some View {
            Form {
                Text.shell("Saved").accessibilityIdentifier("native.investment.action.saved")
                if let pending, ledger.book?.journal.contains(where: { $0.command == pending.command }) == true {
                    NativeInvestmentActionFacts(value: pending, locale: locale)
                }
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }
                .accessibilityIdentifier("native.investment.action.done")
            }
        }

        private func decimal(_ text: String, digits: Int) -> ExactDecimal? {
            try? NativeLocalizedDecimalInput.parse(
                text, maximumFractionDigits: digits, localeIdentifier: locale.identifier)
        }

    }

    extension NativeInvestmentActionForm {
        /// The typed intent, or nil while a required field is empty or invalid.
        private var kind: NativeInvestmentActionKind? {
            let reasonGiven = !input.reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            switch route.kind {
            case .split:
                guard reasonGiven, let numerator = decimal(first, digits: 6),
                    let denominator = decimal(second, digits: 6)
                else { return nil }
                return .split(numerator: numerator, denominator: denominator)
            case .correction:
                guard reasonGiven, let quantity = decimal(first, digits: precision) else { return nil }
                if second.isEmpty { return .correction(quantity: quantity, addedCost: nil) }
                guard let cost = try? LocalizedMoneyInput.parse(second, currency: currency, locale: locale)
                else { return nil }
                return .correction(quantity: quantity, addedCost: cost)
            case .distribution:
                guard let unit, let amount = try? LocalizedMoneyInput.parse(first, currency: currency, locale: locale)
                else { return nil }
                return .distribution(amount: amount, unit: unit)
            }
        }

        // swiftlint:disable:next cyclomatic_complexity
        private func advance() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading else { return }
            busy = true; defer { busy = false }
            if pending == nil {
                guard let kind, let read = ledger.financialRead else { return }
                refusal = nil; failed = false
                do {
                    pending = try NativeInvestmentActionPreparation.prepare(
                        input, kind: kind, read: read, deviceID: ledger.deviceID,
                        at: NativeFinancialDay.instant(referenceDate))
                    focused = false
                } catch let error as DomainValidationError {
                    switch error {
                    case .investmentActionEndlessRatio: refusal = .endlessRatio
                    case .investmentActionNoChange: refusal = .noChange
                    case .investmentActionBeforeLaterHistory: refusal = .laterHistory
                    case .investmentActionNothingHeld: refusal = .nothingHeld
                    case .outOfRange("asset quantity precision"): refusal = .precision
                    default: refusal = .unavailable
                    }
                    return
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
            saved = await ledger.commit(
                pending.command, expectedBasis: pending.expectedBasis, at: NativeFinancialDay.instant(referenceDate))
            failed = !saved; unknown = !saved && ledger.failure == .unknownOutcome
        }

        private func discard(close: Bool) async {
            guard !busy else { return }
            if let pending {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: pending.command.identity.operationID,
                    payloadDigest: pending.command.identity.payloadDigest, expectedBasis: pending.expectedBasis)
                switch outcome {
                case .saved: saved = true; return
                case .blocked: failed = true; unknown = true; return
                case .discarded: self.pending = nil; retained = false
                }
            }
            failed = false; unknown = false
            if close { dismiss(); return }
            // The discarded review had an operation ID, so another attempt takes a fresh identity on the current read.
            guard
                let source = ledger.book?.capital.holdings.first(where: { $0.position.id == input.source.position.id })
            else { refusal = .unavailable; return }
            let old = input
            input = .init(source: source, cutoff: old.cutoff, timeZoneIdentifier: old.timeZoneIdentifier)
            input.date = old.date; input.reason = old.reason
        }

        private var unitID: Binding<UUID?> {
            .init(
                get: { unit?.id.rawValue },
                set: { value in
                    unit = value.map { .init(spaceID: input.source.position.metadata.spaceID, id: .init($0)) }
                })
        }
        private var units: [AccountUnit] {
            ledger.book?.units.filter { unit in
                unit.currency == currency && unit.metadata.state.isActive
                    && ledger.book?.accounts.contains { $0.id == unit.account.id && $0.metadata.state.isActive } == true
            } ?? []
        }
        private func accountName(_ unit: AccountUnit) -> String {
            let name =
                hidden
                ? Localizer(locale: locale)("Account")
                : ledger.book?.accounts.first { $0.id == unit.account.id }?.name ?? ""
            return name + " · " + unit.currency.code
        }
        private var date: Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(input.date) ?? Date() },
                set: { if let day = NativeFinancialDay.from($0) { input.date = day } })
        }
        private var dateRange: ClosedRange<Date> {
            let lower = (try? input.source.position.basis.asOf.adding(days: 1)).flatMap(NativeFinancialDay.display)
            let upper = NativeFinancialDay.display(input.cutoff) ?? Date()
            return min(lower ?? upper, upper)...upper
        }
    }
#endif
