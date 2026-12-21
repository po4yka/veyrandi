#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRuleCommandContent: View {
        let value: ClassificationRule
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            if hidden {
                Text.shell("Rule")
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading) {
                        Text.shell("When all conditions match").font(Font.allo(.body, weight: .medium))
                            .accessibilityIdentifier("native.rules.review.conditions")
                        ForEach(Array(value.conditions.enumerated()), id: \.offset) { _, condition in
                            NativeRuleConditionContent(condition: condition)
                        }
                    }
                    VStack(alignment: .leading) {
                        Text.shell("Then set").font(Font.allo(.body, weight: .medium))
                        NativeRuleActionContent(action: value.action)
                    }
                    LabeledContent {
                        Text(value.rank, format: .number).foregroundStyle(.primary)
                    } label: {
                        Text.shell("Priority")
                    }
                    Text.shell(value.metadata.state.isActive ? "Active" : "Archived")
                }
                .foregroundStyle(.primary)
            }
        }
    }

    struct NativeRuleConditionContent: View {
        let condition: RuleCondition
        @Environment(NativeLedgerSession.self) private var ledger
        var body: some View {
            content.foregroundStyle(.primary)
        }
        @ViewBuilder private var content: some View {
            switch condition {
            case .account(let reference): line("Account", ledger.book?.accounts.first { $0.id == reference.id }?.name)
            case .counterparty(let reference):
                line("Payee", ledger.book?.catalog.counterparties.first { $0.id == reference.id }?.name)
            case .currency(let value): line("Currency", value.code)
            case .purpose(let value):
                LabeledContent {
                    Text.shell(LocalizedStringKey(value.nativeTitle)).foregroundStyle(.primary)
                } label: {
                    Text.shell("Record type")
                }
            case .textContains(let text): line("Payee name contains", text)
            }
        }
        private func line(_ title: LocalizedStringKey, _ value: String?) -> some View {
            LabeledContent {
                if let value { Text(verbatim: value).foregroundStyle(.primary) } else { Text.shell("Unavailable") }
            } label: {
                Text.shell(title)
            }
        }
    }

    struct NativeRuleActionContent: View {
        let action: RuleAction
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        private var tags: [ScopedReference<Tag>] {
            action.tags.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
        }
        var body: some View {
            content.foregroundStyle(.primary)
        }
        @ViewBuilder private var content: some View {
            if hidden {
                Text.shell("Amounts are hidden")
            } else {
                if let reference = action.accountUnit {
                    LabeledContent {
                        if let book = ledger.book {
                            Text(
                                verbatim: (NativeAccountUnitLabel.textIfInBook(
                                    for: reference, in: book, hidden: false, locale: locale))
                                    ?? Localizer(locale: locale)("Unavailable")
                            ).foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("native.rules.review.accountName")
                        } else {
                            Text.shell("Unavailable")
                        }
                    } label: {
                        Text.shell("Account")
                    }
                }
                if let reference = action.category {
                    LabeledContent {
                        if let category = ledger.book?.catalog.categories.first(where: { $0.id == reference.id }) {
                            Text(verbatim: category.name).foregroundStyle(.primary)
                        } else {
                            Text.shell("Unavailable")
                        }
                    } label: {
                        Text.shell("Category")
                    }
                }
                ForEach(tags, id: \.id) { reference in
                    LabeledContent {
                        if let tag = ledger.book?.catalog.tags.first(where: { $0.id == reference.id }) {
                            Text(verbatim: tag.name).foregroundStyle(.primary)
                        } else {
                            Text.shell("Unavailable")
                        }
                    } label: {
                        Text.shell("Tag")
                    }
                }
                if action.excludedFromReports { Text.shell("Excluded from reports") }
            }
        }
    }
#endif
