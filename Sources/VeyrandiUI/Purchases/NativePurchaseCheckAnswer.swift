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
                sentence.font(Font.allo(.body, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                if !hidden, check.answer == .gap(.noBudget), let setBudget {
                    Button(action: setBudget) { Text.shell("Set a budget") }
                        .buttonStyle(.actionCapsule)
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
                let (name, estimated) = (value.envelope.name, value.isEstimated)
                let spoken = text.spokenMoney(value.after, estimated: estimated, phrase: true)
                Text.shell("It fits: \(text.money(value.after, estimated: estimated)) left in \(name) after it.")
                    .accessibilityLabel(Text.shell("It fits: \(spoken) left in \(name) after it."))
            case .over(let value):
                let (over, name, estimated) = (value.after.negated(), value.envelope.name, value.isEstimated)
                let spoken = text.spokenMoney(over, estimated: estimated, phrase: true)
                Text.shell("Over \(name) by \(text.money(over, estimated: estimated)).")
                    .accessibilityLabel(Text.shell("Over \(name) by \(spoken)."))
            case .allowance(let value):
                if let short = value.shortBy {
                    Text.shell("Short by \(text.money(short)) until the period ends.")
                } else {
                    Text.shell("After it, \(text.money(value.perDay)) a day is left.")
                }
            case .gap(.chooseCategory):
                Text.shell("No category is chosen.")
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
