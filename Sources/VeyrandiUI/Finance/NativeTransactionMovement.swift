#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTransactionMovement: View {
        let movement: AccountMovement
        let event: LedgerEvent
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var accountName: String {
            guard let book = ledger.book else { return Localizer(locale: locale)("Unavailable") }
            return
                (NativeAccountUnitLabel.textIfInBook(
                    for: movement.accountUnit, in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }

        private var refundParts: Result<[NativeLifeTimePart], any Error>? {
            guard event.components.contains(where: { $0.id == movement.component.id && $0.purpose == .refund }) else {
                return nil
            }
            return Result {
                try ledger.lifeTimeRefunds.parts(
                    component: movement.component.id, original: movement.amount, date: event.dates.financialDate)
            }
        }

        var body: some View {
            LabeledContent {
                if hidden {
                    Text(HeroFigure.parts(for: .hidden(movement.amount.currency), locale: locale))
                        .foregroundStyle(Lumen.secondaryInk)
                        .accessibilityLabel(Text.shell("Amounts are hidden"))
                } else {
                    NativeFigureAmount(
                        money: movement.amount, day: event.dates.financialDate, meaning: .change, signed: true,
                        parts: refundParts
                    )
                    .foregroundStyle(Lumen.secondaryInk)
                }
            } label: {
                Text(verbatim: accountName)
            }
        }
    }
#endif
