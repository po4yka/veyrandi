#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEntryTemplateContext: View {
        let entry: NativeEntrySession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        private var money: Money? {
            entry.draft?.namedTemplate?.candidate.amount
                ?? entry.draft?.repeatedEvent?.components.first { $0.purpose != .fee }?.amount
        }
        private var currency: Currency? { entry.draft?.namedTemplate?.currency ?? money?.currency }
        var body: some View {
            if let currency {
                Section {
                    if let template = entry.draft?.namedTemplate {
                        if hidden { Text.shell("Template") } else { Text(verbatim: template.name) }
                    }
                    LabeledContent {
                        Text(verbatim: currency.code).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Original currency")
                    }
                    .accessibilityIdentifier("native.entry.originalCurrency")
                    if !hidden, let money {
                        LabeledContent {
                            Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit()
                                .foregroundStyle(Color.primary)
                        } label: {
                            Text.shell("Original amount")
                        }
                        .accessibilityIdentifier("native.entry.originalAmount")
                    }
                    if entry.draft?.source == nil {
                        Text.shell("Choose an account and review the original currency before saving this record.")
                            .foregroundStyle(Color.primary).accessibilityIdentifier("native.entry.defaultNeedsChoice")
                    } else if entry.draft?.amountCurrency != currency && entry.draft?.amountText.isEmpty == true {
                        Text.shell("The account uses a different currency. Enter the amount again.")
                            .foregroundStyle(Color.primary)
                    }
                }
            }
        }
    }
#endif
