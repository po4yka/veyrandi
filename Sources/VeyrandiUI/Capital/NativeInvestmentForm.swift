#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeInvestmentForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativePalette) private var palette
        private let locale: Locale
        @State var input: NativeInvestmentInput
        @State private var quantityText = ""
        @State private var ownershipText = ""
        @State private var costText = ""
        @State private var knownCost = false
        @State private var pending: NativeInvestmentPrepared?
        @State private var saved = false
        @State private var busy = false
        @State private var failed = false
        @State private var unknown = false
        @State private var askDiscard = false
        @State private var typed: Field?
        @FocusState private var focused: Field?
        private enum Field: Hashable { case name, symbol, unitName, quantity, ownership, cost }

        init(input: NativeInvestmentInput, locale: Locale) {
            _input = State(initialValue: input); self.locale = locale
        }
        var body: some View {
            NavigationStack {
                Group { if saved { completion } else { editor } }
                    .navigationTitle(Text.shell("New investment holding"))
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        if !saved {
                            ToolbarItem(placement: .cancellationAction) {
                                Button {
                                    askDiscard = true
                                } label: {
                                    Text.shell("Cancel")
                                }.disabled(busy || unknown)
                            }
                            if usesToolbarDone { inputActions.toolbarContent }
                        }
                    }
            }
            .interactiveDismissDisabled(!saved)
            .onChange(of: focused) { _, _ in typed = nil }
            .onChange(of: hidden) { _, _ in
                focused = nil; typed = nil
            }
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
        private var editor: some View {
            ScrollViewReader { proxy in
                LumenForm {
                    identitySection
                    openingSection
                    failureState
                }
                .disabled(busy)
                .accessibilityIdentifier("native.investment.form")
                .safeAreaBar(edge: .bottom) {
                    if !usesToolbarSave { inputActions }
                }
                .onScrollGeometryChange(for: CGSize.self) { geometry in
                    geometry.visibleRect.size
                } action: { _, _ in
                    if let focused { proxy.scrollTo(focused, anchor: .center) }
                }
            }
        }

        private var openingSection: some View {
            Section {
                Picker(selection: currency) {
                    Text.shell("Choose currency").tag(Optional<String>.none)
                    NativeCurrencyOptions(identifier: "native.investment.currency")
                } label: {
                    Text.shell("Cost currency")
                }
                .accessibilityIdentifier("native.investment.currency")
                field(
                    "Position quantity", text: $quantityText, field: .quantity, id: "native.investment.quantity"
                )
                field(
                    "Ownership percent", text: $ownershipText, field: .ownership,
                    id: "native.investment.ownership")
                Toggle(isOn: $knownCost) { Text.shell("Cost basis is known") }.accessibilityIdentifier(
                    "native.investment.knownCost")
                if knownCost {
                    field(
                        "Full position cost basis", text: $costText, field: .cost, id: "native.investment.cost")
                }
                DatePicker(selection: anchored, displayedComponents: .date) { Text.shell("Position date") }
                    .accessibilityIdentifier("native.investment.date")
                NativeInvestmentLinkFields(input: $input)
                Text.shell("Saving a holding does not change account cash.").font(.footnote)
            }
            .disabled(busy || pending != nil)
        }

        private var identitySection: some View {
            Section {
                TextField(text: $input.name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }.focused(
                    $focused, equals: .name
                )
                .accessibilityIdentifier("native.investment.name").id(Field.name)
                TextField(text: $input.symbol) { Text.shell("Symbol (optional)").foregroundStyle(Lumen.secondaryInk) }
                    .focused(
                        $focused, equals: .symbol
                    ).id(Field.symbol)
                TextField(text: $input.unitName) { Text.shell("Quantity unit").foregroundStyle(Lumen.secondaryInk) }
                    .focused(
                        $focused, equals: .unitName
                    ).accessibilityIdentifier("native.investment.unitName").id(Field.unitName)
                Picker(selection: $input.kind) {
                    Text.shell("Shares").tag(AssetKind.share)
                    Text.shell("Fund").tag(AssetKind.fund)
                    Text.shell("Bond").tag(AssetKind.bond)
                    Text.shell("Crypto asset").tag(AssetKind.crypto)
                    Text.shell("Property").tag(AssetKind.property)
                    Text.shell("Vehicle").tag(AssetKind.vehicle)
                    Text.shell("Other asset").tag(AssetKind.other)
                } label: {
                    Text.shell("Asset kind")
                }
                .accessibilityIdentifier("native.investment.kind")
                Stepper(value: $input.quantityPrecision, in: 0...38) {
                    LabeledContent {
                        Text(verbatim: String(input.quantityPrecision)).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Quantity precision")
                    }
                }
                .accessibilityIdentifier("native.investment.precision")
            }
            .disabled(busy || pending != nil)
        }
        @ViewBuilder private var failureState: some View {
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
        private var opening: NativeInvestmentOpening? {
            guard let currency = input.currency,
                let quantity = try? NativeLocalizedDecimalInput.parse(
                    quantityText, maximumFractionDigits: input.quantityPrecision, localeIdentifier: locale.identifier),
                let ownership = try? NativeLocalizedDecimalInput.parse(
                    ownershipText, maximumFractionDigits: 126, localeIdentifier: locale.identifier)
            else { return nil }
            let cost: Money?
            if knownCost {
                guard
                    let amount = try? NativeLocalizedDecimalInput.parse(
                        costText, maximumFractionDigits: 128, localeIdentifier: locale.identifier)
                else { return nil }
                cost = Money(amount, currency: currency)
            } else {
                cost = nil
            }
            return try? .init(quantity: quantity, ownershipPercent: ownership, cost: cost)
        }
        private var currency: Binding<String?> {
            .init(get: { input.currency?.code }, set: { input.currency = $0.flatMap { try? Currency(code: $0) } })
        }
        private var anchored: Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(input.date) ?? Date() },
                set: { if let date = NativeFinancialDay.from($0) { input.date = date } })
        }
        private func field(_ title: LocalizedStringKey, text: Binding<String>, field: Field, id: String) -> some View {
            let binding = Binding<String>(
                get: { hidden && !(focused == field && typed == field) ? "" : text.wrappedValue },
                set: {
                    text.wrappedValue = $0; typed = field
                })
            return NativeInvestmentFieldLayout {
                Text.shell(title).fixedSize(horizontal: false, vertical: true)
                TextField(text: binding) {
                    Text.shell(hidden ? "Amounts are hidden" : "Value").foregroundStyle(Lumen.secondaryInk)
                }
                .keyboardType(.numbersAndPunctuation).autocorrectionDisabled().focused($focused, equals: field)
                .accessibilityIdentifier(id)
                .accessibilityLabel(Text.shell(title))
            }.id(field)
        }
    }
    extension NativeInvestmentForm {
        private var usesToolbarDone: Bool {
            focused != nil && (verticalSizeClass == .compact || textSize.isAccessibilitySize)
        }

        private var usesToolbarSave: Bool {
            focused != nil && verticalSizeClass == .compact
        }

        private var inputActions: NativeInvestmentInputActions<some View, some View> {
            NativeInvestmentInputActions(
                showsFooterDone: focused != nil && !usesToolbarDone, saveInToolbar: usesToolbarSave,
                doneIdentifier: "native.investment.inputDone", done: { focused = nil },
                regularSave: regularSave, compactSave: compactSave)
        }

        private var regularSave: some View {
            Button {
                Task { await save() }
            } label: {
                Text.shell(unknown ? "Check save status" : "Save holding")
                    .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
            }
            .lumenPrimaryAction().controlSize(.large).frame(maxWidth: .infinity)
            .disabled(busy || ledger.isSaving || ledger.isLoading || (pending == nil && opening == nil))
            .accessibilityIdentifier("native.investment.save")
        }

        private var compactSave: some View {
            Button {
                Task { await save() }
            } label: {
                Text.shell(unknown ? "Check save status" : "Save holding")
            }
            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            .disabled(busy || ledger.isSaving || ledger.isLoading || (pending == nil && opening == nil))
            .accessibilityIdentifier("native.investment.save")
        }

        private var completion: some View {
            LumenForm {
                Text.shell("Holding saved").accessibilityIdentifier("native.investment.saved")
                if let pending, ledger.book?.journal.contains(where: { $0.command == pending.command }) == true {
                    acceptedSummary(pending)
                }
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.investment.done")
            }
        }
        private func acceptedSummary(_ pending: NativeInvestmentPrepared) -> some View {
            Group {
                Text(
                    verbatim: hidden
                        ? Localizer(locale: locale)("Investment holding")
                        : pending.asset.asset.definition.name)
                LabeledContent {
                    Text(verbatim: pending.holding.costCurrency.code).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Cost currency")
                }
                LabeledContent {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Amounts are hidden")
                            : pending.holding.position.basis.quantity.decimalValue.formatted(
                                .number.locale(locale).precision(.fractionLength(0...38)))
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Position quantity")
                }
                LabeledContent {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Amounts are hidden")
                            : Localizer(locale: locale).ownershipPercent(pending.holding.position.basis.ownership)
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Ownership")
                }
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else if let cost = pending.holding.position.basis.cost {
                        Text(verbatim: Localizer(locale: locale).capitalAmount(cost))
                    } else {
                        Text.shell("Unknown cost basis")
                    }
                } label: {
                    Text.shell("Full position cost basis")
                }
            }
        }
        private func save() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading, let read = ledger.financialRead else { return }
            busy = true; defer { busy = false }
            do {
                if pending == nil {
                    guard let opening else { return }
                    pending = try NativeInvestmentPreparation.prepare(
                        input, opening: opening, read: read, deviceID: ledger.deviceID, at: Date())
                }
                guard let pending else { return }
                saved = await ledger.commit(pending.command, expectedBasis: pending.expectedBasis, at: Date())
                failed = !saved; unknown = !saved && ledger.failure == .unknownOutcome
                focused = nil
            } catch { failed = true }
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
                case .discarded: self.pending = nil
                }
            }
            failed = false; unknown = false
            if close {
                dismiss()
            } else {
                let old = input
                input = .init(spaceID: old.spaceID, cutoff: old.cutoff)
                input.name = old.name; input.symbol = old.symbol; input.unitName = old.unitName
                input.kind = old.kind; input.quantityPrecision = old.quantityPrecision; input.currency = old.currency
                input.account = old.account; input.date = old.date; input.included = old.included
            }
        }
    }

    struct NativeInvestmentInputActions<Save: View, CompactSave: View>: View {
        @Environment(\.dynamicTypeSize) private var textSize
        let showsFooterDone: Bool
        let saveInToolbar: Bool
        let doneIdentifier: String
        let done: () -> Void
        let regularSave: Save
        let compactSave: CompactSave

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 8))
                : AnyLayout(HStackLayout(spacing: 8))
            layout {
                if showsFooterDone {
                    Button(action: done) { Text.shell("Done") }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier(doneIdentifier)
                }
                regularSave
            }
            .padding()
        }

        @ToolbarContentBuilder var toolbarContent: some ToolbarContent {
            ToolbarItem(placement: saveInToolbar ? .topBarLeading : .confirmationAction) {
                Button(action: done) {
                    Text.shell("Done").fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 8)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityIdentifier(doneIdentifier)
            }
            if saveInToolbar {
                ToolbarItem(placement: .confirmationAction) { compactSave }
            }
        }
    }

    struct NativeInvestmentFieldLayout<Content: View>: View {
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        let content: Content

        init(@ViewBuilder content: () -> Content) { self.content = content() }

        var body: some View {
            let layout =
                verticalSizeClass == .compact
                ? AnyLayout(HStackLayout(alignment: .lastTextBaseline, spacing: 8))
                : AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            layout { content }
        }
    }
#endif
