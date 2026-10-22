#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeEntryForm: View {
        let entry: NativeEntrySession
        @Environment(\.locale) private var locale
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @FocusState private var focusedField: String?
        @State private var typedFields: Set<String> = []

        var body: some View {
            ScrollViewReader { proxy in
                Form {
                    inputSection
                    NativeOverviewEntryContext(entry: entry)
                    templateSection
                    if entry.defaultsUnavailable {
                        Section { Text.shell("Entry defaults could not be opened. Your entries remain available.") }
                    }
                    reviewSection
                    failureSection
                }
                .accessibilityIdentifier("native.entry.form")
                .safeAreaInset(edge: .bottom) {
                    if !usesCompactInputActions { inputActions }
                }
                .onGeometryChange(for: CGRect.self) { geometry in
                    let insets = geometry.safeAreaInsets, size = geometry.size
                    return CGRect(
                        x: insets.leading, y: insets.top, width: max(0, size.width - insets.leading - insets.trailing),
                        height: max(0, size.height - insets.top - insets.bottom))
                } action: { _ in
                    if let focusedField { proxy.scrollTo(focusedField, anchor: .center) }
                }
            }
            .toolbar {
                if usesCompactInputActions {
                    inputActions.toolbarContent
                }
            }
            .navigationTitle(Text.shell(entry.draft?.original == nil ? "New record" : "Edit record"))
            .onAppear {
                if entry.inputMode == .amountFirst, entry.draft?.amountText.isEmpty == true {
                    focusedField = "native.entry.amount"
                }
            }
            .onChange(of: focusedField) { _, _ in typedFields.removeAll() }
            .onChange(of: hidden) { _, _ in
                focusedField = nil; typedFields.removeAll()
            }
        }

        @ViewBuilder private var templateSection: some View {
            if let principal = entry.draft?.template?.components.first(where: { $0.purpose != .fee }) {
                Section {
                    LabeledContent {
                        Text(verbatim: principal.amount.currency.code)
                    } label: {
                        Text.shell("Original currency")
                    }
                    .accessibilityIdentifier("native.entry.originalCurrency")
                    if !hidden {
                        LabeledContent {
                            Text(verbatim: Localizer(locale: locale).money(principal.amount)).monospacedDigit()
                        } label: {
                            Text.shell("Original amount")
                        }
                        .accessibilityIdentifier("native.entry.originalAmount")
                    }
                    if entry.draft?.source == nil {
                        Text.shell("Choose an account and review the original currency before saving this record.")
                            .font(.footnote).foregroundStyle(.secondary)
                            .accessibilityIdentifier("native.entry.defaultNeedsChoice")
                    }
                }
            }
        }

        @ViewBuilder private var inputSection: some View {
            Section {
                Text(verbatim: shell.space.name)
                    .accessibilityIdentifier("native.entry.space")
                if entry.inputMode == .amountFirst {
                    amountField("Amount", keyPath: \.amountText, identifier: "native.entry.amount")
                }
                kindPicker
                accountPicker("Account", selection: \.source, identifier: "native.entry.account")
                LabeledContent {
                    Text(verbatim: inputLocale.decimalSeparator ?? ".")
                } label: {
                    Text.shell("Decimal separator")
                }
                if entry.inputMode != .amountFirst {
                    amountField("Amount", keyPath: \.amountText, identifier: "native.entry.amount")
                }
                if case .unavailable = entry.defaultSelection {
                    Text.shell("The default account is unavailable. Choose an active account.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if entry.draft?.kind != .transfer || entry.draft?.category != nil { categoryPicker }
                transferTerms
                DatePicker(selection: dateBinding, displayedComponents: .date) { Text.shell("Date") }
                    .accessibilityIdentifier("native.entry.date")
                if hidden {
                    LabeledContent {
                        Text.shell("Amounts are hidden")
                    } label: {
                        Text.shell("Note")
                    }
                } else {
                    TextField(text: binding(\.note, fallback: ""), axis: .vertical) { Text.shell("Note") }
                        .focused($focusedField, equals: "native.entry.note")
                        .accessibilityIdentifier("native.entry.note").id("native.entry.note")
                }
            }
            .disabled(entry.busy || entry.draft?.prepared != nil)
        }

        @ViewBuilder private var reviewSection: some View {
            if entry.draft?.prepared != nil {
                Section {
                    Text.shell("This reviewed command is retained until its outcome is resolved.")
                    Button {
                        Task { await entry.reviewAgain() }
                    } label: {
                        Text.shell("Review changes")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(entry.busy).accessibilityIdentifier("native.entry.reviewAgain")
                }
            }
        }

        @ViewBuilder private var failureSection: some View {
            if let failure = entry.failure {
                Section { Text.shell(failureKey(failure)).foregroundStyle(.secondary) }
                    .accessibilityIdentifier("native.entry.failure")
            }
        }

        @ViewBuilder private var transferTerms: some View {
            if entry.draft?.kind == .transfer {
                accountPicker(
                    "Destination account", selection: \.destination, identifier: "native.entry.destination")
                if crossCurrency {
                    amountField("Received amount", keyPath: \.receivedText, identifier: "native.entry.received")
                    TextField(text: projectedInput(\.rateText, identifier: "native.entry.rate")) {
                        Text.shell("Destination per source")
                    }
                    .keyboardType(.numbersAndPunctuation).accessibilityIdentifier("native.entry.rate")
                    .focused($focusedField, equals: "native.entry.rate").id("native.entry.rate")
                    Text.shell("The exact rate and both original amounts are retained with this transfer.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                amountField("Fee", keyPath: \.feeText, identifier: "native.entry.fee")
            }
        }

    }

    extension NativeEntryForm {
        private var usesCompactInputActions: Bool { verticalSizeClass == .compact && focusedField != nil }

        private var inputActions: NativeEntryInputActions {
            NativeEntryInputActions(
                focused: focusedField != nil, retrying: entry.draft?.prepared != nil,
                saveUnavailable: entry.busy || (entry.draft?.prepared == nil && parsedAmounts == nil),
                done: { focusedField = nil }, save: save)
        }

        private func save() {
            let amounts = parsedAmounts
            focusedField = nil
            Task { await entry.save(amounts: amounts) }
        }

        @ViewBuilder private var kindPicker: some View {
            if hidden {
                Menu {
                    ForEach(NativeEntryKind.allCases, id: \.self) { kind in
                        Button {
                            entry.updateInput { $0.kind = kind }
                        } label: {
                            Text.shell(LocalizedStringKey(kind.rawValue.capitalized))
                        }
                    }
                } label: {
                    Text.shell("Record type")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("native.entry.kind")
            } else {
                Picker(selection: binding(\.kind, fallback: .expense)) {
                    ForEach(NativeEntryKind.allCases, id: \.self) { kind in
                        Text.shell(LocalizedStringKey(kind.rawValue.capitalized)).tag(kind)
                    }
                } label: {
                    Text.shell("Record type")
                }
                .accessibilityIdentifier("native.entry.kind")
            }
        }

        private func projectedInput(
            _ path: WritableKeyPath<NativeEntryDraft, String>, identifier: String
        ) -> Binding<String> {
            Binding(
                get: {
                    !hidden || (focusedField == identifier && typedFields.contains(identifier))
                        ? entry.draft?[keyPath: path] ?? "" : ""
                },
                set: { value in
                    guard !hidden || focusedField == identifier else { return }
                    typedFields.insert(identifier)
                    entry.updateInput { $0[keyPath: path] = value }
                })
        }
        private var units: [AccountUnit] {
            entry.ledger.book?.units.filter { unit in
                unit.metadata.state.isActive
                    && entry.ledger.book?.accounts.contains(where: {
                        $0.id == unit.account.id && $0.metadata.state.isActive
                    }) == true
            } ?? []
        }
        private func unit(_ ref: ScopedReference<AccountUnit>?) -> AccountUnit? {
            entry.ledger.book?.units.first { $0.id == ref?.id && $0.metadata.spaceID == ref?.spaceID }
        }
        private var crossCurrency: Bool {
            guard let source = unit(entry.draft?.source), let destination = unit(entry.draft?.destination) else {
                return false
            }
            return source.currency != destination.currency
        }
        private var inputLocale: Locale { .init(identifier: entry.draft?.inputLocaleIdentifier ?? locale.identifier) }
        private var parsedAmounts: NativeEntryAmounts? {
            guard let draft = entry.draft, let source = unit(draft.source) else { return nil }
            do {
                let amount = try LocalizedMoneyInput.parse(
                    draft.amountText, currency: source.currency, locale: inputLocale)
                try amount.requirePositive()
                guard draft.kind == .transfer else { return .init(amount: amount) }
                guard let destination = unit(draft.destination) else { return nil }
                let received =
                    crossCurrency
                    ? try LocalizedMoneyInput.parse(
                        draft.receivedText, currency: destination.currency, locale: inputLocale)
                    : nil
                let fee =
                    draft.feeText.isEmpty
                    ? nil : try LocalizedMoneyInput.parse(draft.feeText, currency: source.currency, locale: inputLocale)
                let rate = crossCurrency ? try transferRate(draft, source: source, destination: destination) : nil
                return .init(amount: amount, received: received, fee: fee, rate: rate)
            } catch { return nil }
        }

        private func transferRate(
            _ draft: NativeEntryDraft, source: AccountUnit, destination: AccountUnit
        ) throws -> ExchangeRateBasis {
            let value = try NativeEntryRateInput.parse(draft.rateText, locale: inputLocale)
            let pair = CurrencyPair(source: source.currency, destination: destination.currency)
            let captured = (draft.original ?? draft.template)?.content.conversionRates.first {
                $0.pair == pair && $0.rate == value
            }
            if let captured { return captured }
            return try .init(
                pair: pair, rate: value,
                provenance: .init(source: "Manual entry", date: draft.date, manualOverride: true))
        }

        private func binding<Value>(_ keyPath: WritableKeyPath<NativeEntryDraft, Value>, fallback: Value) -> Binding<
            Value
        > {
            Binding(
                get: { entry.draft?[keyPath: keyPath] ?? fallback },
                set: { value in
                    entry.updateInput { $0[keyPath: keyPath] = value }
                })
        }
        private var dateBinding: Binding<Date> {
            Binding(
                get: {
                    guard let date = entry.draft?.date else { return Date() }
                    return Calendar(identifier: .gregorian).date(
                        from: .init(year: date.year, month: date.month, day: date.day)) ?? Date()
                },
                set: { value in
                    let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: value)
                    guard let year = parts.year, let month = parts.month, let day = parts.day,
                        let date = try? FinancialDate(year: year, month: month, day: day)
                    else { return }
                    entry.updateInput { $0.date = date }
                })
        }
        private var entryCategories: [VeyrandiCore.Category] {
            let purpose: ComponentPurpose = entry.draft?.kind == .income ? .income : .expense
            return entry.ledger.book?.catalog.categories.filter {
                $0.metadata.state.isActive
                    && $0.applicability.permits(
                        purpose, direction: entry.draft?.kind == .income ? .incoming : .outgoing)
            } ?? []
        }
        private func accountPicker(
            _ title: LocalizedStringKey, selection: WritableKeyPath<NativeEntryDraft, ScopedReference<AccountUnit>?>,
            identifier: String
        ) -> some View {
            Picker(selection: binding(selection, fallback: nil)) {
                Text.shell("Choose account").tag(Optional<ScopedReference<AccountUnit>>.none)
                ForEach(units, id: \.id) { unit in
                    Text(verbatim: accountUnitLabel(unit))
                        .tag(Optional(ScopedReference<AccountUnit>(spaceID: entry.ledger.spaceID, id: unit.id)))
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityIdentifier(identifier)
        }
        private func accountUnitLabel(_ unit: AccountUnit) -> String {
            guard let book = entry.ledger.book else { return Localizer(locale: locale)("Unavailable") }
            return
                (try? NativeAccountUnitLabel.text(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }
        private func amountField(
            _ title: LocalizedStringKey, keyPath: WritableKeyPath<NativeEntryDraft, String>, identifier: String
        ) -> some View {
            LabeledContent {
                HStack {
                    TextField(text: projectedInput(keyPath, identifier: identifier)) { Text.shell(title) }
                        .keyboardType(.numbersAndPunctuation).multilineTextAlignment(.trailing)
                        .accessibilityIdentifier(identifier)
                        .focused($focusedField, equals: identifier).id(identifier)
                    Text(
                        verbatim: unit(keyPath == \.receivedText ? entry.draft?.destination : entry.draft?.source)?
                            .currency.code ?? ""
                    )
                    .foregroundStyle(.secondary)
                }
            } label: {
                Text.shell(title)
            }
            .labeledContentStyle(NativeEntryCompactLabeledContentStyle())
        }
        private func failureKey(_ failure: NativeEntrySession.Failure) -> LocalizedStringKey {
            switch failure {
            case .draftStorage: "Your draft could not be stored. Keep this form open and retry."
            case .invalidInput: "Check the amount, accounts, date and conversion rate. Your entries remain available."
            case .unresolved: "The save outcome is unknown. Retry the original command or check its outcome."
            case .changedSource:
                "The account or record changed, or the save failed. Review before changing this command."
            }
        }
    }
    extension NativeEntryForm {
        private var unavailableCategory: ScopedReference<VeyrandiCore.Category>? {
            guard let retained = entry.draft?.category,
                !entryCategories.contains(where: { $0.id == retained.id })
            else { return nil }
            return retained
        }
        private var retainedArchivedCategory: VeyrandiCore.Category? {
            guard let draft = entry.draft, let book = entry.ledger.book, let original = draft.original,
                book.events.contains(original), let reference = draft.category,
                reference.spaceID == book.spaceID,
                let split = original.content.classifications.first, split.category == reference,
                let component = original.components.first(where: { $0.id == split.component.id }),
                let category = book.catalog.categories.first(where: { $0.id == reference.id }),
                category.metadata.state == .archived,
                category.applicability.permits(
                    component.purpose,
                    direction: draft.kind == .income ? .incoming : .outgoing)
            else { return nil }
            return category
        }
        private var categoryPicker: some View {
            Group {
                Picker(selection: binding(\.category, fallback: nil)) {
                    Text.shell("No category").tag(Optional<ScopedReference<VeyrandiCore.Category>>.none)
                    if let retained = unavailableCategory {
                        if let archived = retainedArchivedCategory {
                            Text.shell("Archived category · \(archived.name)")
                                .tag(Optional(retained)).disabled(true)
                        } else {
                            Text.shell("Unavailable category").tag(Optional(retained)).disabled(true)
                        }
                    }
                    ForEach(entryCategories, id: \.id) { category in
                        Text(verbatim: category.name).tag(
                            Optional(
                                ScopedReference<VeyrandiCore.Category>(spaceID: entry.ledger.spaceID, id: category.id)))
                    }
                } label: {
                    Text.shell("Category")
                }
                .accessibilityIdentifier("native.entry.category")
                if retainedArchivedCategory != nil {
                    Text.shell(
                        "The original category is archived. Keep it for this record or choose an active category."
                    )
                    .font(.footnote).foregroundStyle(.secondary)
                    .accessibilityIdentifier("native.entry.category.archived")
                }
            }
        }

    }
#endif
