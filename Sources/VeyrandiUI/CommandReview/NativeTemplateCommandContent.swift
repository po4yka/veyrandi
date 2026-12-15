#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTemplateCommandContent: View {
        let value: EntryTemplate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        var body: some View {
            if hidden {
                Text.shell("Amounts are hidden")
            } else {
                if let purpose = value.candidate.purpose { NativeRuleConditionContent(condition: .purpose(purpose)) }
                LabeledContent {
                    Text(verbatim: value.currency.code).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Currency")
                }
                LabeledContent {
                    if let amount = value.candidate.amount {
                        Text(verbatim: Localizer(locale: locale).money(amount)).monospacedDigit()
                            .foregroundStyle(Color.primary)
                    } else {
                        Text.shell("Not set").foregroundStyle(Color.primary)
                    }
                } label: {
                    Text.shell("Amount")
                }
                NativeRuleActionContent(
                    action: .init(
                        category: value.candidate.category, tags: value.details.associations.tags,
                        excludedFromReports: value.details.excludedFromReports, accountUnit: value.candidate.accountUnit
                    ))
                if let payee = value.details.associations.counterparty {
                    NativeRuleConditionContent(condition: .counterparty(payee))
                }
                if let note = value.details.note {
                    LabeledContent {
                        Text(verbatim: note).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Note")
                    }
                    .labeledContentStyle(NativeEntryCompactLabeledContentStyle())
                }
            }
        }
    }
#endif
