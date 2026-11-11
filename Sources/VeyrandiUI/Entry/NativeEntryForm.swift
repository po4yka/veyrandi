#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeEntryForm: View {
        let entry: NativeEntrySession
        /// Closes the entry after a planned payment replaced its record.
        var finishPlanned: () -> Void = {}
        @Environment(\.locale) private var locale
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @FocusState private var focusedField: String?
        @State private var typedFields: Set<String> = []
        @State private var templateEditor: NativeCatalogEditorRoute?
        @State private var planning = false
        @State private var planSaved = false
        @State private var moreDetails = false
        @State private var attachmentRemoval: NativeAttachmentRemoval?
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            ScrollViewReader { proxy in
                Form {
                    NativePlanEntryContext(payment: entry.draft?.planPayment)
                    inputSection
                    NativeOverviewEntryContext(entry: entry)
                    NativeEntryTemplateContext(entry: entry)
                    if entry.defaultsUnavailable {
                        Section { Text.shell("Entry defaults could not be opened. Your entries remain available.") }
                    }
                    NativeEntryConflictSection(entry: entry, amounts: parsedAmounts)
                    saveAsTemplate
                    reviewSection
                    failureSection
                }
                .accessibilityIdentifier("native.entry.form")
                .modifier(NativeReadableColumn(width: NativeReadableColumn.recordWidth))
                .safeAreaInset(edge: .bottom) {
                    if !usesCompactInputActions { inputActions }
                }
                .nativeResultHaptic(.success, when: entry.saved)
                .nativeResultHaptic(.error, when: entry.saveWasBlocked)
                .onChange(of: !entry.busy && entry.failure != nil) { _, failed in
                    if failed { proxy.scrollTo("native.entry.failure", anchor: .center) }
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
            .sheet(item: $templateEditor) { NativeCatalogEditor(route: $0) }
            .sheet(
                isPresented: $planning, onDismiss: { if planSaved { finishPlanned() } },
                content: { NativeRepeatingPaymentForm(original: nil, seed: plannedSeed) { planSaved = true } }
            )
            .task { if currencySession?.hasLoaded == false { await currencySession?.load() } }
            .onAppear {
                if entry.inputMode == .amountFirst, entry.draft?.amountText.isEmpty == true {
                    focusedField = "native.entry.amount"
                }
            }
            .onChange(of: focusedField) { previous, _ in
                typedFields.removeAll()
                if previous == "native.entry.amount" { evaluateArithmetic() }
            }
            .nativeAttachmentRemovalQuestion($attachmentRemoval)
            .onChange(of: hidden) { _, _ in
                focusedField = nil; typedFields.removeAll()
            }
        }

        private var hiddenFields: Set<NativeEntryOptionalField> { entry.defaults?.hiddenFields ?? [] }
        private func shows(_ field: NativeEntryOptionalField, filled: Bool) -> Bool {
            filled || !hiddenFields.contains(field)
        }

        @ViewBuilder private var inputSection: some View {
            Section {
                Text(verbatim: shell.space.name)
                    .accessibilityIdentifier("native.entry.space")
                NativeEntryArchivedAccountBanner(entry: entry)
                if entry.inputMode == .amountFirst {
                    amountField("Amount", keyPath: \.amountText, identifier: "native.entry.amount")
                    // Amount first: the payee follows the amount, and the later fields wait under More details.
                    NativeEntryCatalogFields(entry: entry, hidden: hiddenFields)
                    head
                    DisclosureGroup(isExpanded: $moreDetails) {
                        rest
                    } label: {
                        Text.shell("More details")
                    }
                    .accessibilityIdentifier("native.entry.moreDetails")
                } else {
                    head
                    rest
                }
                NativeEntryDuplicateHint(entry: entry)
            }
            .disabled(entry.busy || entry.draft?.prepared != nil)
            if let draft = entry.draft, draft.original == nil {
                NativeTransactionAttachments(event: draft.eventID) { attachmentRemoval = $0 }
            }
        }

        /// The type, the account and the amount of the full form.
        @ViewBuilder private var head: some View {
            if entry.draft?.planPayment == nil { NativeEntryKindPicker(entry: entry, planned: $planning) }
            accountPicker("Account", selection: \.source, identifier: "native.entry.account")
            LabeledContent {
                Text(verbatim: inputLocale.decimalSeparator ?? ".")
            } label: {
                Text.shell("Decimal separator")
            }
            if entry.inputMode != .amountFirst {
                amountField("Amount", keyPath: \.amountText, identifier: "native.entry.amount")
            }
            if entry.draft?.planPayment == nil {
                NativeEntryConversionRows(entry: entry, rates: rates, inputLocale: inputLocale)
            }
            if case .unavailable = entry.defaultSelection {
                Text.shell("The default account is unavailable. Choose an active account.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }

        /// Category, payee and tags, transfer terms, date, location and note.
        @ViewBuilder private var rest: some View {
            if entry.draft?.kind != .transfer || entry.draft?.category != nil {
                NativeEntryCategoryPicker(entry: entry)
            }
            if entry.inputMode != .amountFirst { NativeEntryCatalogFields(entry: entry, hidden: hiddenFields) }
            transferTerms
            dateRow
            if shows(.location, filled: entry.draft?.place != nil) { NativeEntryLocationRow(entry: entry) }
            if shows(.note, filled: entry.draft?.note.isEmpty == false) { noteRow }
        }

        /// With amount arithmetic, `12.50+3` becomes the exact sum when the field loses focus.
        private func evaluateArithmetic() {
            guard entry.defaults?.arithmetic == true, let draft = entry.draft, let source = unit(draft.source),
                draft.amountText.dropFirst().contains(where: { "+-\u{2212}".contains($0) })
            else { return }
            let currency = draft.foreignCurrency ?? source.currency
            guard
                let value = try? NativeEntryArithmetic.evaluate(
                    draft.amountText, maximumFractionDigits: currency.minorUnits,
                    localeIdentifier: inputLocale.identifier)
            else { return }
            entry.updateInput { $0.amountText = LocalizedMoneyInput.text(Money(value, currency: currency), locale: inputLocale) }
        }

        @ViewBuilder private var noteRow: some View {
            if hidden {
                LabeledContent {
                    Text.shell("Amounts are hidden")
                } label: {
                    Text.shell("Note")
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text.shell("Note").accessibilityHidden(true)
                    TextField(text: binding(\.note, fallback: ""), axis: .vertical) { Text.shell("Note") }
                        .focused($focusedField, equals: "native.entry.note")
                        .accessibilityIdentifier("native.entry.note").id("native.entry.note")
                }
            }
        }

        /// The draft stays open under the editor, and the editor stores only the template.
        @ViewBuilder private var saveAsTemplate: some View {
            if let draft = templatableDraft {
                Section {
                    Button {
                        openTemplateEditor(draft)
                    } label: {
                        Text.shell("Save as template")
                    }
                    .disabled(entry.busy || draft.source == nil)
                    .accessibilityIdentifier("native.entry.saveTemplate")
                }
            }
        }

        private var templatableDraft: NativeEntryDraft? {
            guard let draft = entry.draft, draft.original == nil, draft.prepared == nil else { return nil }
            return draft.kind == .expense || draft.kind == .income ? draft : nil
        }

        private func openTemplateEditor(_ draft: NativeEntryDraft) {
            guard let book = entry.ledger.book,
                let seed = try? NativeTemplateSeed.template(
                    from: draft, amount: parsedInputAmount, in: book, at: Date())
            else { return }
            templateEditor = .init(prefill: seed, locale: inputLocale)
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
                Section {
                    Text.shell(failureKey(failure))
                        .foregroundStyle(Color("ShellSecondaryLabel", bundle: VeyrandiTypography.localizationBundle))
                        .accessibilityIdentifier("native.entry.failure")
                }
                .id("native.entry.failure")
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
            evaluateArithmetic()
            let amounts = parsedAmounts
            focusedField = nil
            Task { await entry.save(amounts: amounts) }
        }

        /// A foreign amount stays out: the plan has the currency of its account.
        private var plannedSeed: NativePlannedPaymentSeed? {
            guard let draft = entry.draft else { return nil }
            let amount = parsedInputAmount.flatMap { $0.currency == unit(draft.source)?.currency ? $0 : nil }
            return .init(
                amount: amount, unit: draft.source?.id, category: draft.category?.id, note: draft.note,
                date: draft.date)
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
        /// A plan payment is an actual payment in the currency of its stage, so the form offers no later day and no
        /// other currency.
        @ViewBuilder private var dateRow: some View {
            if entry.draft?.planPayment != nil {
                DatePicker(
                    selection: dateBinding, in: ...NativeFinancialDay.instant(referenceDate),
                    displayedComponents: .date
                ) { Text.shell("Date") }
                .accessibilityIdentifier("native.entry.date")
            } else {
                DatePicker(selection: dateBinding, displayedComponents: .date) { Text.shell("Date") }
                    .accessibilityIdentifier("native.entry.date")
            }
        }

        private var planCurrency: Currency? {
            guard let payment = entry.draft?.planPayment else { return nil }
            let plan = life?.book?.plans.first { $0.id == payment.plan }
            return plan?.stages.first { $0.id == payment.stage }?.amount.currency
        }

        private var units: [AccountUnit] {
            entry.ledger.book?.units.filter { unit in
                (planCurrency == nil || unit.currency == planCurrency) && unit.metadata.state.isActive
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
        private var rates: [ExchangeRateBasis] { currencySession?.value?.activeRates ?? [] }
        /// The typed amount in its own currency, also when the rate is still missing.
        private var parsedInputAmount: Money? {
            guard let draft = entry.draft, let source = unit(draft.source) else { return nil }
            guard
                let amount = try? LocalizedMoneyInput.parse(
                    draft.amountText, currency: draft.foreignCurrency ?? source.currency, locale: inputLocale),
                amount.isPositive
            else { return nil }
            return amount
        }
        private var parsedAmounts: NativeEntryAmounts? {
            guard let draft = entry.draft, let source = unit(draft.source), let amount = parsedInputAmount else {
                return nil
            }
            do {
                guard draft.kind == .transfer else {
                    guard amount.currency != source.currency else { return .init(amount: amount) }
                    return .init(
                        amount: amount,
                        rate: try NativeEntryRate.basis(
                            for: draft, source: amount.currency, destination: source.currency, rates: rates,
                            locale: inputLocale))
                }
                guard let destination = unit(draft.destination) else { return nil }
                let received =
                    crossCurrency
                    ? try LocalizedMoneyInput.parse(
                        draft.receivedText, currency: destination.currency, locale: inputLocale)
                    : nil
                let fee =
                    draft.feeText.isEmpty
                    ? nil : try LocalizedMoneyInput.parse(draft.feeText, currency: source.currency, locale: inputLocale)
                let rate =
                    crossCurrency
                    ? try NativeEntryRate.basis(
                        for: draft, source: source.currency, destination: destination.currency, rates: [],
                        locale: inputLocale) : nil
                return .init(amount: amount, received: received, fee: fee, rate: rate)
            } catch { return nil }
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
        private func accountPicker(
            _ title: LocalizedStringKey, selection: WritableKeyPath<NativeEntryDraft, ScopedReference<AccountUnit>?>,
            identifier: String
        ) -> some View {
            NativeAccountUnitPicker(
                title: title, placeholder: "Choose account", selection: binding(selection, fallback: nil),
                units: units, unitLabel: accountUnitLabel
            )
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
                        .keyboardType(keyboard(for: keyPath)).multilineTextAlignment(.trailing)
                        .accessibilityIdentifier(identifier)
                        .focused($focusedField, equals: identifier).id(identifier)
                    Text(
                        verbatim: (keyPath == \.amountText ? entry.draft?.foreignCurrency?.code : nil)
                            ?? unit(keyPath == \.receivedText ? entry.draft?.destination : entry.draft?.source)?
                            .currency.code ?? (keyPath == \.amountText ? entry.draft?.amountCurrency?.code : nil) ?? ""
                    )
                    .foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .labeledContentStyle(NativeEntryCompactLabeledContentStyle())
        }
        /// The decimal pad has no sign keys, so arithmetic and the calculator keypad use the full keyboard.
        private func keyboard(for keyPath: WritableKeyPath<NativeEntryDraft, String>) -> UIKeyboardType {
            guard keyPath == \.amountText, let defaults = entry.defaults else { return .numbersAndPunctuation }
            return defaults.keypad == .decimal && !defaults.arithmetic ? .decimalPad : .numbersAndPunctuation
        }

        private func failureKey(_ failure: NativeEntrySession.Failure) -> LocalizedStringKey {
            switch failure {
            case .draftStorage: "Your draft could not be stored. Keep this form open and retry."
            case .invalidInput: "Check the amounts, accounts and record details. Your entries remain available."
            case .unresolved: "The save outcome is unknown. Retry the original command or check its outcome."
            case .changedSource:
                "The account or record changed, or the save failed. Review before changing this command."
            }
        }
    }
#endif
