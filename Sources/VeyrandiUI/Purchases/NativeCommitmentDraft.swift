#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCommitmentDraft: Equatable {
        var kind = NativeCommitmentKind.cap
        var amount = ""
        var currency: Currency?
        var category: EntityID<VeyrandiCore.Category>?
        var period = NativeCapPeriod.weekly
        var days = 14
        var paused = false

        init(kind: NativeCommitmentKind, currency: Currency?) {
            self.kind = kind
            self.currency = currency
        }

        init(_ commitment: NativeSpendingCommitment, locale: Locale) {
            paused = commitment.paused
            switch commitment.rule {
            case .waitAtOrAbove(let money, let waitDays):
                kind = .wait; currency = money.currency; days = waitDays
                amount = LocalizedMoneyInput.text(money, locale: locale)
            case .cap(let id, let value, let limit):
                category = id; period = value; currency = limit.currency
                amount = LocalizedMoneyInput.text(limit, locale: locale)
            }
        }

        func rule(locale: Locale) -> NativeCommitmentRule? {
            guard let currency, let money = LocalizedMoneyInput.money(amount, currency: currency, locale: locale),
                money.amount > .zero
            else { return nil }
            if kind == .wait { return .waitAtOrAbove(money, days: days) }
            guard let category else { return nil }
            return .cap(category: category, period: period, limit: money)
        }
    }

    struct NativeCommitmentFields: View {
        @Binding var draft: NativeCommitmentDraft
        let currencies: [Currency]
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            TextField(text: $draft.amount) {
                Text.shell(draft.kind == .cap ? "Cap" : "From amount").foregroundStyle(Lumen.secondaryInk)
            }
            .fieldKeyboard(.decimalPad)
            .accessibilityIdentifier("native.purchases.commitment.amount")
            LumenPicker(selection: $draft.currency) {
                ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
            } label: {
                Text.shell("Currency")
            }
            switch draft.kind {
            case .cap: cap
            case .wait:
                Stepper(value: $draft.days, in: NativeCommitmentRule.waitDaysRange) {
                    Text.shell("Wait \(draft.days) days")
                }
                .accessibilityIdentifier("native.purchases.commitment.days")
            }
        }

        @ViewBuilder private var cap: some View {
            LumenPicker(selection: $draft.category) {
                Text.shell("Choose a category").tag(EntityID<VeyrandiCore.Category>?.none)
                ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                    Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                }
            } label: {
                Text.shell("Category")
            }
            .accessibilityIdentifier("native.purchases.commitment.category")
            LumenPicker(selection: $draft.period) {
                Text.shell("Every week").tag(NativeCapPeriod.weekly)
                Text.shell("Every month").tag(NativeCapPeriod.monthly)
            } label: {
                Text.shell("Period")
            }
        }
    }
#endif
