#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeInvestmentForm: View {
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.dismiss) var dismiss
        @Environment(\.amountsHidden) var hidden
        @Environment(\.verticalSizeClass) var verticalSizeClass
        @Environment(\.dynamicTypeSize) var textSize
        @Environment(\.nativePalette) var palette
        let locale: Locale
        @State var input: NativeInvestmentInput
        @State var quantityText = ""
        @State var ownershipText = "100"
        @State var priceText = ""
        @State var moreDetails = false
        let untouched: NativeInvestmentInput
        @State var costText = ""
        @State var knownCost = false
        @State var pending: NativeInvestmentPrepared?
        @State var saved = false
        @State var busy = false
        @State var failed = false
        @State var unknown = false
        @State var askDiscard = false
        @State var typed: Field?
        @FocusState var focused: Field?
        enum Field: Hashable { case name, symbol, unitName, quantity, ownership, cost, price }

        init(input: NativeInvestmentInput, locale: Locale) {
            _input = State(initialValue: input); untouched = input; self.locale = locale
        }
        private var changed: Bool {
            pending != nil || input != untouched || knownCost || ownershipText != "100"
                || [quantityText, costText, priceText].contains { !$0.isEmpty }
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
                                    if changed { askDiscard = true } else { dismiss() }
                                } label: {
                                    Text.shell("Cancel")
                                }.disabled(busy || unknown)
                            }
                            if usesToolbarDone { inputActions.toolbarContent }
                        }
                    }
            }
            .interactiveDismissDisabled(!saved && (changed || busy || unknown))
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
        var editor: some View {
            ScrollViewReader { proxy in
                LumenForm {
                    identitySection
                    openingSection
                    detailsSection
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

        var openingSection: some View {
            Section {
                Picker(selection: currency) {
                    Text.shell("Choose currency").tag(Optional<String>.none)
                    NativeCurrencyOptions(identifier: "native.investment.currency")
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityIdentifier("native.investment.currency")
                field(
                    "Quantity", text: $quantityText, field: .quantity, id: "native.investment.quantity"
                )
                field(
                    "Current price of one unit · optional", text: $priceText, field: .price,
                    id: "native.investment.openingPrice")
                Toggle(isOn: $knownCost) { Text.shell("I know what I paid") }.accessibilityIdentifier(
                    "native.investment.knownCost")
                if knownCost {
                    field(
                        "Paid for the whole holding", text: $costText, field: .cost, id: "native.investment.cost")
                }
                DatePicker(selection: anchored, displayedComponents: .date) { Text.shell("Date") }
                    .accessibilityIdentifier("native.investment.date")
            } footer: {
                Text.shell("Account balances stay unchanged.").font(Font.allo(.footnote))
                    .foregroundStyle(Lumen.secondaryInk)
            }
            .disabled(busy || pending != nil)
        }
    }

    extension NativeInvestmentForm {
        var detailsSection: some View {
            Section {
                DisclosureGroup(isExpanded: $moreDetails) {
                    TextField(text: $input.symbol) {
                        Text.shell("Symbol (optional)").foregroundStyle(Lumen.secondaryInk)
                    }
                    .focused($focused, equals: .symbol).id(Field.symbol)
                    LabeledContent {
                        TextField(text: $input.unitName) {
                            Text.shell("Quantity unit").foregroundStyle(Lumen.secondaryInk)
                        }
                        .multilineTextAlignment(.trailing).focused($focused, equals: .unitName)
                        .accessibilityLabel(Text.shell("Quantity unit"))
                        .accessibilityIdentifier("native.investment.unitName").id(Field.unitName)
                    } label: {
                        Text.shell("Quantity unit")
                    }
                    Stepper(value: $input.quantityPrecision, in: 0...38) {
                        LabeledContent {
                            Text(verbatim: String(input.quantityPrecision)).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Decimal places")
                        }
                    }
                    .accessibilityIdentifier("native.investment.precision")
                    field(
                        "Your share, percent", text: $ownershipText, field: .ownership,
                        id: "native.investment.ownership")
                    NativeInvestmentLinkFields(input: $input)
                } label: {
                    Text.shell("More details").accessibilityIdentifier("native.investment.moreDetails")
                }
            }
            .disabled(busy || pending != nil)
        }

        var identitySection: some View {
            Section {
                TextField(text: $input.name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }.focused(
                    $focused, equals: .name
                )
                .accessibilityIdentifier("native.investment.name").id(Field.name)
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
            }
            .disabled(busy || pending != nil)
        }
        @ViewBuilder var failureState: some View {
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
        var opening: NativeInvestmentOpening? {
            guard let currency = input.currency,
                let quantity = NativeLocalizedDecimalInput.value(
                    quantityText, maximumFractionDigits: input.quantityPrecision, localeIdentifier: locale.identifier),
                let ownership = NativeLocalizedDecimalInput.value(
                    ownershipText, maximumFractionDigits: 126, localeIdentifier: locale.identifier)
            else { return nil }
            let cost: Money?
            if knownCost {
                guard
                    let amount = NativeLocalizedDecimalInput.value(
                        costText, maximumFractionDigits: 128, localeIdentifier: locale.identifier)
                else { return nil }
                cost = Money(amount, currency: currency)
            } else {
                cost = nil
            }
            var price: Money?
            if !priceText.isEmpty {
                guard
                    let amount = NativeLocalizedDecimalInput.value(
                        priceText, maximumFractionDigits: 128, localeIdentifier: locale.identifier)
                else { return nil }
                price = Money(amount, currency: currency)
            }
            return NativeInvestmentOpening.value(
                quantity: quantity, ownershipPercent: ownership, cost: cost, price: price)
        }
        var currency: Binding<String?> {
            .init(get: { input.currency?.code }, set: { input.currency = $0.flatMap(Currency.init(supportedCode:)) })
        }
        var anchored: Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(input.date) ?? ledger.now() },
                set: { if let date = NativeFinancialDay.from($0) { input.date = date } })
        }
        func field(_ title: LocalizedStringKey, text: Binding<String>, field: Field, id: String) -> some View {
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
                .fieldKeyboard(.decimalPad).autocorrectionDisabled().focused($focused, equals: field)
                .accessibilityIdentifier(id)
                .accessibilityLabel(Text.shell(title))
            }.id(field)
        }
    }
    struct NativeInvestmentInputActions<Save: View, CompactSave: View>: View {
        @Environment(\.dynamicTypeSize) var textSize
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
        @Environment(\.verticalSizeClass) var verticalSizeClass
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
