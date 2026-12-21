#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEntryCatalogFields: View {
        let entry: NativeEntrySession
        var hidden: Set<NativeEntryOptionalField> = []
        var onlyDetails = false
        var choosePayee: () -> Void = {}
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(\.locale) var locale
        @State private var failed = false
        @State private var expanded = false
        private var showsPayee: Bool {
            entry.draft?.counterparty != nil || (!hidden.contains(.payee) && entry.draft?.kind != .transfer)
        }
        private var income: Bool { entry.draft?.kind == .income }
        var body: some View {
            if onlyDetails {
                if !amountsHidden, let book = entry.book { details(book) }
            } else if amountsHidden {
                LabeledContent {
                    Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Payee and tags")
                }
            } else if let book = entry.book {
                if showsPayee { payee(book) }
                previousPayee(in: book)
                if unavailablePayee(book) {
                    Text.shell(
                        income
                            ? "This payer is archived or unavailable. Choose an active payer for a new record."
                            : "This payee is archived or unavailable. Choose an active payee for a new record."
                    )
                }
                if entry.draft?.ruleChoiceConfirmed != true { suggestion(book) }
                if failed { Text.shell("The rule result changed. Review the current details.") }
                if entry.inputMode != .amountFirst { group(book) }
            }
        }

        private func group(_ book: LedgerBook) -> some View {
            DisclosureGroup(isExpanded: $expanded) {
                details(book)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell(hidden.contains(.tags) && tags.wrappedValue.isEmpty ? "Reports" : "Tags and reports")
                    if !expanded {
                        Text(verbatim: summary(book)).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            .lineLimit(2)
                    }
                }
                .accessibilityIdentifier("native.entry.reports")
            }
            .onChange(of: entry.saveWasBlocked) { _, blocked in
                if blocked { expanded = true }
            }
        }

        private func summary(_ book: LedgerBook) -> String {
            let localizer = Localizer(locale: locale)
            let reports = localizer(
                entry.draft?.excludedFromReports == true ? "Excluded from reports" : "Included in reports")
            if hidden.contains(.tags), tags.wrappedValue.isEmpty { return reports }
            let label = tagNames(tags.wrappedValue, in: book)
            return [label, reports].joined(separator: " · ")
        }

        @ViewBuilder private func details(_ book: LedgerBook) -> some View {
            if !hidden.contains(.tags) || entry.draft?.tags.isEmpty == false {
                if onlyDetails {
                    DisclosureGroup {
                        NativeCatalogTagSelection(book: book, selected: tags)
                    } label: {
                        Text.shell("Tags")
                            .accessibilityIdentifier("native.entry.tags")
                    }
                } else {
                    NativeCatalogTagSelection(book: book, selected: tags)
                }
            }
            Toggle(
                isOn: .init(
                    get: { entry.draft?.excludedFromReports ?? false },
                    set: { value in entry.updateInput { $0.excludedFromReports = value } })
            ) {
                Text.shell("Exclude from reports")
            }
            previousReportSettings(in: book)
        }

        private func unavailablePayee(_ book: LedgerBook) -> Bool {
            guard let selected = entry.draft?.counterparty else { return false }
            return book.catalog.counterparties.first { $0.id == selected.id }?.metadata.state.isActive != true
        }
        private var tags: Binding<Set<ScopedReference<Tag>>> {
            .init(get: { entry.draft?.tags ?? [] }, set: { value in entry.updateInput { $0.tags = value } })
        }
        private func payee(_ book: LedgerBook) -> some View {
            let selected = book.catalog.counterparties.first { $0.id == entry.draft?.counterparty?.id }
            return NativeEntryPageRow(open: choosePayee) {
                LabeledContent {
                    Group {
                        if let selected {
                            Text(verbatim: selected.name)
                        } else if entry.draft?.counterparty != nil {
                            Text.shell(income ? "Unavailable payer" : "Unavailable payee")
                        } else {
                            Text.shell(entry.inputMode == .amountFirst ? "Optional" : "Not set")
                        }
                    }
                    .foregroundStyle(Lumen.secondaryInk).fixedSize(horizontal: false, vertical: true)
                } label: {
                    Text.shell(income ? "Payer" : "Payee")
                }
                .font(entry.inputMode == .amountFirst ? .footnote : .body)
            }
            .accessibilityIdentifier("native.entry.payee")
        }
        @ViewBuilder private func suggestion(_ book: LedgerBook) -> some View {
            if let draft = entry.draft, let result = NativeRuleSuggestion.resolveIfAvailable(draft, in: book) {
                switch result {
                case .none: EmptyView()
                case .suggested(let action):
                    VStack(alignment: .leading) {
                        Text.shell("Matching rules suggest these details:")
                        ForEach(NativeRuleSuggestion.effectiveRulesIfAvailable(draft, in: book), id: \.id) { rule in
                            LabeledContent {
                                Text(rule.rank, format: .number).foregroundStyle(Lumen.secondaryInk)
                            } label: {
                                Text.shell("Priority")
                            }
                            ForEach(Array(rule.conditions.enumerated()), id: \.offset) { _, condition in
                                NativeRuleConditionContent(condition: condition)
                            }
                        }
                        NativeRuleActionContent(action: action)
                        if changesCurrency(action, book: book) {
                            Text.shell("The rule changes currency. Enter the amounts again after applying it.")
                        }
                    }.accessibilityIdentifier("native.entry.ruleSuggestion")
                    Button {
                        failed = !entry.useSuggestedRule()
                    } label: {
                        Text.shell("Use rule")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.entry.useRule")
                    Button {
                        entry.updateInput { $0.ruleChoiceConfirmed = true }
                    } label: {
                        Text.shell("Use my details")
                    }
                    .buttonStyle(.actionCapsule)
                case .conflict:
                    Text.shell("Matching rules have different results. Choose this record's details.")
                        .accessibilityIdentifier("native.entry.ruleConflict")
                    manualChoice
                case .unavailable:
                    Text.shell(
                        "A payee, account, category or tag is unavailable. Review this record's details.")
                    manualChoice
                }
            }
        }
        private func changesCurrency(_ action: RuleAction, book: LedgerBook) -> Bool {
            guard let target = action.accountUnit, let source = entry.draft?.source,
                let old = book.units.first(where: { $0.id == source.id }),
                let next = book.units.first(where: { $0.id == target.id })
            else { return false }
            return old.currency != next.currency
        }
        private var manualChoice: some View {
            Button {
                entry.updateInput { $0.ruleChoiceConfirmed = true }
            } label: {
                Text.shell("Use my details")
            }
            .buttonStyle(.actionCapsule).accessibilityIdentifier("native.entry.ruleChoice")
        }
    }
#endif
