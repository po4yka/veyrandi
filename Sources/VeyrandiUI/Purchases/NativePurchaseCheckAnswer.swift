#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePurchaseCheckAnswer: View {
        let check: NativePurchaseCheck
        var setBudget: (() -> Void)?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                sentence.font(.body.weight(.medium)).fixedSize(horizontal: false, vertical: true)
                if !hidden, check.answer == .gap(.noBudget), let setBudget {
                    Button(action: setBudget) { Text.shell("Set a budget") }
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("native.purchases.check.setBudget")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.purchases.check.answer")
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        @ViewBuilder private var sentence: some View {
            switch check.answer {
            case .fits where hidden, .over where hidden, .allowance where hidden:
                Text.shell("Amounts are hidden.")
            case .fits(let value):
                Text.shell("It fits: \(text.money(value.after)) left in \(value.envelope.name) after it.")
            case .over(let value):
                Text.shell("Over \(value.envelope.name) by \(text.money(value.after.negated())).")
            case .allowance(let value):
                if let short = value.shortBy {
                    Text.shell("Short by \(text.money(short)) until the period ends.")
                } else {
                    Text.shell("After it, \(text.money(value.perDay)) a day is left.")
                }
            case .gap(.chooseCategory):
                Text.shell("Choose a category to see if it fits a budget.")
            case .gap(.noBudget):
                Text.shell("No budget covers this category.")
            case .gap(.noCurrentPeriod):
                Text.shell("No budget period covers today.")
            case .gap(let reason):
                NativeCheckGapText.text(reason, text)
            }
        }
    }
#endif
