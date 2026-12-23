#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    @propertyWrapper
    struct CommitmentReadings: DynamicProperty {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currency
        @PurchaseText private var text
        @Figures private var figures

        @MainActor var wrappedValue: NativeCommitmentReadings {
            .init(
                ledger: ledger, hidden: hidden, today: ledger.financialDay(referenceDate), currency: currency,
                text: text, figures: figures)
        }
    }

    @MainActor
    struct NativeCommitmentReadings {
        let ledger: NativeLedgerSession
        let hidden: Bool
        let today: FinancialDate?
        let currency: NativeCurrencySession?
        let text: NativePurchaseText
        let figures: FigureRenderer

        func describe(_ rule: NativeCommitmentRule, spoken: Bool = false) -> Text {
            switch rule {
            case .waitAtOrAbove(let amount, let days):
                return Text.shell("Wait \(days) days at or above \(shown(amount, spoken: spoken))")
            case .cap(let category, let period, let limit):
                let name =
                    hidden
                    ? Localizer(locale: text.locale)("Category")
                    : NativePurchaseCatalog.categoryName(category, in: ledger.book) ?? ""
                return period == .weekly
                    ? Text.shell("\(name): at most \(shown(limit, spoken: spoken)) a week")
                    : Text.shell("\(name): at most \(shown(limit, spoken: spoken)) a month")
            }
        }

        private func shown(_ amount: Money, spoken: Bool) -> String {
            guard !hidden else { return NativeBudgetWarningText.hiddenAmount }
            let value = text.amount(amount)
            return spoken ? value.spoken : value.shown
        }

        func cap(_ commitment: NativeSpendingCommitment, at now: Date) -> NativeCapStatus? {
            guard let read = ledger.financialRead, let today, !hidden else { return nil }
            return NativeCommitments.capStatusIfAvailable(
                commitment, at: now, read: read, rates: currency?.value?.activeRates, today: today)
        }

        func waiting(
            _ commitment: NativeSpendingCommitment, in waits: [NativePurchaseWait], at now: Date
        ) -> [NativePurchaseWait] {
            guard case .waitAtOrAbove(let threshold, _)? = commitment.effectiveRule(at: now), !hidden,
                let read = ledger.financialRead, let today
            else { return [] }
            let rates = NativeRatesToday.forPurchaseIfAvailable(
                price: threshold, read: read, rates: currency?.value?.activeRates,
                reportingCurrency: currency?.value?.reportingCurrency, today: today)
            return NativeCommitments.waiting(waits, from: threshold, rates: rates, at: now)
        }

        func color(of rule: NativeCommitmentRule) -> Color? {
            guard case .cap(let id, _, _) = rule, !hidden else { return nil }
            return ledger.book?.catalog.categories.first { $0.id == id }.map { OverviewColors.category($0.color) }
        }

        func time(_ status: NativeCapStatus) -> NativeCapTime? {
            guard let today else { return nil }
            return figures.measure { $0.cap(status, today: today) }
        }

        func amount(_ money: Money, hours: ExactRational?, as meaning: NativeFigure.Meaning) -> (
            shown: String, spoken: String
        ) {
            if let time = figures.text(
                FigureEntry(hours: hours, money: ExactRational(money.amount), as: meaning, estimated: false))
            {
                return time
            }
            return (text.money(money), text.money(money))
        }
    }
#endif
