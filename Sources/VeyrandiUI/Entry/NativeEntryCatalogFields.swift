#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeEntryCatalogFields: View {
        let entry: NativeEntrySession
        var hidden: Set<NativeEntryOptionalField> = []
        @Environment(\.amountsHidden) private var amountsHidden
        @State private var failed = false
        var body: some View {
            if amountsHidden {
                LabeledContent {
                    Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Payee and tags")
                }
            } else if let book = entry.ledger.book {
                if !hidden.contains(.payee) || entry.draft?.counterparty != nil { payee(book) }
                if unavailablePayee(book) {
                    Text.shell(
                        "This payee is archived or unavailable. Choose an active payee for a new record."
                    )
                }
                if !hidden.contains(.tags) || entry.draft?.tags.isEmpty == false {
                    DisclosureGroup {
                        NativeCatalogTagSelection(book: book, selected: tags)
                    } label: {
                        Text.shell("Tags")
                            .accessibilityIdentifier("native.entry.tags")
                    }
                }
                Toggle(
                    isOn: .init(
                        get: { entry.draft?.excludedFromReports ?? false },
                        set: { value in entry.updateInput { $0.excludedFromReports = value } })
                ) {
                    Text.shell("Exclude from reports")
                }
                if entry.draft?.ruleChoiceConfirmed != true { suggestion(book) }
                if failed { Text.shell("The rule result changed. Review the current details.") }
            }
        }
        private func unavailablePayee(_ book: LedgerBook) -> Bool {
            guard let selected = entry.draft?.counterparty else { return false }
            return book.catalog.counterparties.first { $0.id == selected.id }?.metadata.state.isActive != true
        }
        private func missingPayee(_ book: LedgerBook) -> ScopedReference<Counterparty>? {
            guard let selected = entry.draft?.counterparty,
                !book.catalog.counterparties.contains(where: { $0.id == selected.id })
            else { return nil }
            return selected
        }
        private var tags: Binding<Set<ScopedReference<Tag>>> {
            .init(get: { entry.draft?.tags ?? [] }, set: { value in entry.updateInput { $0.tags = value } })
        }
        private func payee(_ book: LedgerBook) -> some View {
            Picker(
                selection: Binding(
                    get: { entry.draft?.counterparty }, set: { value in entry.updateInput { $0.counterparty = value } })
            ) {
                Text.shell("Not set").tag(Optional<ScopedReference<Counterparty>>.none)
                ForEach(
                    book.catalog.counterparties.filter {
                        $0.metadata.state.isActive || $0.id == entry.draft?.counterparty?.id
                    }, id: \.id
                ) { value in
                    Text(verbatim: value.name).tag(Optional(ScopedReference(spaceID: book.spaceID, id: value.id)))
                }
                if let reference = missingPayee(book) {
                    Text.shell("Unavailable payee").tag(Optional(reference)).disabled(true)
                }
            } label: {
                Text.shell("Payee")
            }
            .accessibilityIdentifier("native.entry.payee")
        }
        private func suggestionResult(_ draft: NativeEntryDraft, in book: LedgerBook) -> NativeRuleSuggestion? {
            do {
                return try NativeRuleSuggestion.resolve(draft, in: book)
            } catch {
                NativeFailureLog.record("entry rule suggestion", error)
                return nil
            }
        }

        private func effectiveRules(_ draft: NativeEntryDraft, in book: LedgerBook) -> [ClassificationRule] {
            do {
                return try NativeRuleSuggestion.effectiveRules(draft, in: book)
            } catch {
                NativeFailureLog.record("entry effective rules", error)
                return []
            }
        }

        @ViewBuilder private func suggestion(_ book: LedgerBook) -> some View {
            if let draft = entry.draft, let result = suggestionResult(draft, in: book) {
                switch result {
                case .none: EmptyView()
                case .suggested(let action):
                    VStack(alignment: .leading) {
                        Text.shell("Matching rules suggest these details:")
                        ForEach(effectiveRules(draft, in: book), id: \.id) { rule in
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
