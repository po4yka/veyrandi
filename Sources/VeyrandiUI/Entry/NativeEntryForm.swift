#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEntryForm: View {
        let entry: NativeEntrySession
        var finishPlanned: () -> Void = {}
        @Environment(\.horizontalSizeClass) var widthClass
        @Environment(\.dynamicTypeSize) var textSize
        @State private var page: NativeEntryPage?
        @State private var opened = false
        @Environment(\.nativePalette) var palette
        @Environment(\.accessibilityReduceMotion) var reduceMotion
        @Environment(\.locale) var locale
        @Environment(\.verticalSizeClass) var verticalSizeClass
        @Environment(\.amountsHidden) var hidden
        @FocusState var focusedField: String?
        @State private var typedFields: Set<String> = []
        @State private var templateEditor: NativeCatalogEditorRoute?
        @State private var planning = false
        @State private var planSaved = false
        @State private var moreDetails = false
        @State var visibleCauses: Set<String> = []
        @State private var attachmentRemoval: NativeAttachmentRemoval?
        @Environment(\.nativeCurrencySession) var currencySession
        @Environment(\.nativeLifeSession) var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            ScrollViewReader { proxy in
                LumenForm {
                    NativePlanEntryContext(payment: entry.draft?.planPayment)
                    inputSection
                    NativeOverviewEntryContext(entry: entry)
                    NativeEntryTemplateContext(entry: entry)
                    if entry.defaultsUnavailable {
                        Section { Text.shell("Entry defaults could not be opened. Your entries remain available.") }
                    }
                    NativeEntryConflictSection(entry: entry, amounts: parsedAmounts)
                        .modifier(tracking("native.entry.category.conflict"))
                    saveAsTemplate
                    NativeEntryStatusSections(entry: entry)
                }
                .environment(\.lumenQuietRowEdge, true)
                .contentMargins(.top, entry.inputMode == .amountFirst ? 0 : nil, for: .scrollContent)
                .scrollEdgeEffectStyle(.hard, for: .bottom)
                .accessibilityIdentifier("native.entry.form")
                .modifier(NativeReadableColumn(width: NativeReadableColumn.recordWidth))
                .safeAreaBar(edge: .bottom) {
                    if !usesCompactInputActions {
                        inputActions.frame(maxWidth: NativeReadableColumn.recordWidth)
                            .background {
                                Button {
                                } label: {
                                    Color.clear.contentShape(Rectangle())
                                }
                                .buttonStyle(.plain).accessibilityHidden(true)
                            }
                    }
                }
                .nativeResultHaptic(.error, when: entry.saveWasBlocked)
                .onChange(of: entry.categoryNeedsReview) { _, needsReview in
                    if needsReview {
                        focusedField = nil
                        proxy.scrollTo("native.entry.category.conflict")
                    }
                }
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
            .navigationTitle(Text.shell(formTitle))
            .navigationDestination(item: $page) { destination($0) }
            .sheet(item: $templateEditor) { NativeCatalogEditor(route: $0) }
            .sheet(
                isPresented: $planning, onDismiss: { if planSaved { finishPlanned() } },
                content: { NativeRepeatingPaymentForm(original: nil, seed: plannedSeed) { planSaved = true } }
            )
            .task { if currencySession?.hasLoaded == false { await currencySession?.load() } }
            .onAppear {
                if !opened, entry.inputMode == .amountFirst, entry.draft?.amountText.isEmpty == true {
                    focusedField = "native.entry.amount"
                }
                opened = true
            }
            .onDisappear {
                if entry.inputMode == .amountFirst { focusedField = nil }
            }
            .onChange(of: entry.draft?.kind) { _, _ in
                if entry.inputMode == .amountFirst, entry.draft?.amountText.isEmpty == false {
                    focusedField = nil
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

        func open(_ value: NativeEntryPage) {
            focusedField = nil
            page = value
        }

        @ViewBuilder private func destination(_ value: NativeEntryPage) -> some View {
            switch value {
            case .payee: NativeEntryPartyList(entry: entry, income: entry.draft?.kind == .income)
            case .category: NativeEntryCategoryChoices(entry: entry)
            case .currency:
                if let account = unit(entry.draft?.source) {
                    NativeEntryCurrencyLevel(entry: entry, account: account.currency)
                }
            case .rate:
                if let account = unit(entry.draft?.source), let foreign = entry.draft?.foreignCurrency {
                    NativeEntryRateLevel(entry: entry, foreign: foreign, account: account.currency, rates: rates)
                }
            }
        }

        private var formTitle: LocalizedStringKey {
            guard let draft = entry.draft, draft.original != nil else { return "New record" }
            if hidden { return "Edit record" }
            switch draft.kind {
            case .expense: return "Edit expense"
            case .income: return "Edit income"
            default: return "Edit record"
            }
        }

        private var hiddenFields: Set<NativeEntryOptionalField> { entry.defaults?.hiddenFields ?? [] }

        @ViewBuilder private var inputSection: some View {
            Section {
                spaceAndType
                NativeEntryArchivedAccountBanner(entry: entry)
                if entry.inputMode == .amountFirst {
                    if widthClass == .regular { typeAndAccount }
                    amountField("Amount", keyPath: \.amountText, identifier: "native.entry.amount")
                    NativeEntryCatalogFields(entry: entry, hidden: hiddenFields) { open(.payee) }
                    if widthClass != .regular { typeAndAccount }
                    conversion
                    transferAmounts
                    commonFields
                    NativeEntryDuplicateHint(entry: entry)
                    DisclosureGroup(isExpanded: $moreDetails) {
                        NativeEntryCatalogFields(entry: entry, hidden: hiddenFields, onlyDetails: true)
                        NativeEntryDetails(entry: entry, hiddenFields: hiddenFields, focus: $focusedField)
                    } label: {
                        Text.shell("More details")
                    }
                    .accessibilityIdentifier("native.entry.moreDetails")
                } else {
                    typeAndAccount
                    amountField("Amount", keyPath: \.amountText, identifier: "native.entry.amount")
                    previousAmount
                    conversion
                    transferAmounts
                    commonFields
                    NativeEntryDetails(entry: entry, hiddenFields: hiddenFields, focus: $focusedField)
                    NativeEntryDuplicateHint(entry: entry)
                }
            }
            .disabled(entry.busy || entry.draft?.prepared != nil)
            if let draft = entry.draft, draft.original == nil, entry.inputMode != .amountFirst || moreDetails {
                NativeTransactionAttachments(
                    owner: .event(draft.eventID), now: entry.ledger.now, willChange: entry.attachmentsWillChange,
                    confirmRemoval: { attachmentRemoval = $0 })
            }
        }

    }

    extension NativeEntryForm {
        private var compactHeading: Bool {
            entry.inputMode == .amountFirst && !hidden && !textSize.isAccessibilitySize
                && entry.draft?.planPayment == nil
        }

        var quickRowInset: CGFloat? { compactHeading ? 4 : nil }

        private var quickSwitch: Bool {
            compactHeading && verticalSizeClass != .compact && textSize <= .xLarge
        }

        private var space: some View {
            Group {
                if !hidden || entry.inputMode == .amountFirst {
                    NativeBookDestination(spaceID: entry.spaceID, context: .entry)
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                } else {
                    NativeBookDestination(spaceID: entry.spaceID, context: .name)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("native.entry.space")
        }

        private var spaceAndType: some View {
            Group {
                if quickSwitch {
                    NativeEntryKindPicker(entry: entry, planned: $planning, showsDirections: true)
                } else {
                    HStack {
                        space
                        if compactHeading {
                            Spacer()
                            NativeEntryKindPicker(entry: entry, planned: $planning).labelsHidden().layoutPriority(1)
                        }
                    }
                }
            }
            .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
            .listRowInsets(.vertical, quickRowInset)
        }

        @ViewBuilder private var typeAndAccount: some View {
            if entry.draft?.planPayment == nil, !compactHeading {
                NativeEntryKindPicker(entry: entry, planned: $planning)
            }
            VStack(alignment: .leading, spacing: 0) {
                accountPicker(
                    entry.draft?.kind == .transfer ? "From account" : "Account", selection: \.source,
                    identifier: "native.entry.account")
                if quickSwitch { space.padding(.bottom, 4) }
            }
            .listRowInsets(.vertical, quickRowInset)
            previousAccount()
            if case .unavailable = entry.defaultSelection {
                Text.shell("The default account is unavailable. Choose an active account.")
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
            transferDestination
        }

        @ViewBuilder private var conversion: some View {
            if entry.draft?.planPayment == nil {
                NativeEntryConversionRows(entry: entry, rates: rates, inputLocale: inputLocale) { open(.rate) }
            }
        }

        private var showsCategory: Bool {
            guard let draft = entry.draft, draft.purpose != .depositExposure else { return false }
            return draft.kind != .transfer || draft.category != nil
        }

        @ViewBuilder private var commonFields: some View {
            if showsCategory {
                NativeEntryCategoryPicker(entry: entry) { open(.category) }
                previousCategory
            }
            if entry.inputMode != .amountFirst {
                NativeEntryCatalogFields(entry: entry, hidden: hiddenFields) { open(.payee) }
            }
            dateRow
            previousDate
        }

        @ViewBuilder private var saveAsTemplate: some View {
            if let draft = templatableDraft {
                Section {
                    Button {
                        openTemplateEditor(draft)
                    } label: {
                        Text.shell("Save as template")
                    }
                    .disabled(entry.busy || draft.source == nil || entry.categoryNeedsReview)
                    .accessibilityIdentifier("native.entry.saveTemplate")
                }
            }
        }

        private var templatableDraft: NativeEntryDraft? {
            guard let draft = entry.draft, draft.original == nil, !entry.outcomeUnresolved else { return nil }
            return draft.purpose == .expense || draft.purpose == .income ? draft : nil
        }

        private func openTemplateEditor(_ draft: NativeEntryDraft) {
            guard let book = entry.book,
                let seed = NativeTemplateSeed.templateIfAvailable(
                    from: draft, amount: parsedInputAmount, in: book, at: entry.instant(nil))
            else { return }
            templateEditor = .init(prefill: seed, locale: inputLocale)
        }

    }

    extension NativeEntryForm {
        private func evaluateArithmetic() {
            guard entry.defaults?.arithmetic == true, let draft = entry.draft, let source = unit(draft.source),
                draft.amountText.dropFirst().contains(where: { "+-\u{2212}".contains($0) })
            else { return }
            let currency = draft.foreignCurrency ?? source.currency
            guard
                let value = NativeEntryArithmetic.evaluateIfAvailable(
                    draft.amountText, maximumFractionDigits: currency.minorUnits,
                    localeIdentifier: inputLocale.identifier)
            else { return }
            entry.updateInput {
                $0.amountText = LocalizedMoneyInput.text(Money(value, currency: currency), locale: inputLocale)
            }
        }

        private var usesCompactInputActions: Bool { verticalSizeClass == .compact && focusedField != nil }

        private var inputActions: NativeEntryInputActions {
            NativeEntryInputActions(
                focused: focusedField != nil, editing: entry.draft?.original != nil,
                retrying: entry.outcomeUnresolved,
                saveUnavailable: entry.busy
                    || (entry.draft?.prepared == nil && (parsedAmounts == nil || entry.categoryNeedsReview)),
                reason: saveReason, done: { focusedField = nil }, save: save)
        }

        private func save() {
            evaluateArithmetic()
            let amounts = parsedAmounts
            focusedField = nil
            Task { await entry.save(amounts: amounts) }
        }

        private var plannedSeed: NativePlannedPaymentSeed? {
            guard let draft = entry.draft else { return nil }
            let amount = parsedInputAmount.flatMap { $0.currency == unit(draft.source)?.currency ? $0 : nil }
            return .init(
                direction: draft.kind == .income ? .receivable : .payable, amount: amount, unit: draft.source?.id,
                category: draft.category?.id, note: draft.note, date: draft.date)
        }

        func projectedInput(
            _ path: WritableKeyPath<NativeEntryDraft, String>, identifier: String
        ) -> Binding<String> {
            Binding(
                get: {
                    !hidden || (focusedField == identifier && typedFields.contains(identifier))
                        ? entry.input(path, fallback: "") : ""
                },
                set: { value in
                    guard !hidden || focusedField == identifier else { return }
                    typedFields.insert(identifier)
                    entry.updateInput { $0[keyPath: path] = value }
                })
        }
        @ViewBuilder private var dateRow: some View {
            if entry.draft?.planPayment != nil {
                DatePicker(
                    selection: dateBinding, in: ...entry.instant(referenceDate),
                    displayedComponents: .date
                ) { Text.shell("Date") }
                .accessibilityIdentifier("native.entry.date")
            } else {
                DatePicker(selection: dateBinding, displayedComponents: .date) { Text.shell("Date") }
                    .accessibilityIdentifier("native.entry.date")
            }
        }

    }

#endif
