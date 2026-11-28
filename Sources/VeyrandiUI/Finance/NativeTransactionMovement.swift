#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeTransactionMovement: View {
        let movement: AccountMovement
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var accountName: String {
            guard let book = ledger.book else { return Localizer(locale: locale)("Unavailable") }
            do {
                return try NativeAccountUnitLabel.text(
                    for: movement.accountUnit, in: book, hidden: hidden, locale: locale)
            } catch {
                NativeFailureLog.record("transaction account label", error)
                return Localizer(locale: locale)("Unavailable")
            }
        }

        var body: some View {
            LabeledContent {
                if hidden {
                    Text(HeroFigure.parts(for: .hidden(movement.amount.currency), locale: locale))
                        .foregroundStyle(Lumen.secondaryInk)
                        .accessibilityLabel(Text.shell("Amounts are hidden"))
                } else {
                    Text(verbatim: Localizer(locale: locale).money(movement.amount, signed: true)).monospacedDigit()
                        .foregroundStyle(Lumen.secondaryInk)
                }
            } label: {
                Text(verbatim: accountName)
            }
        }
    }
#endif
