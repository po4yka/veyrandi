#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeReviewedCommandContent {
        @ViewBuilder func retainedQuote(_ value: InvestmentAsset) -> some View {
            if let read = ledger.financialRead {
                switch Result(catching: { try NativeInvestmentRetainedPreparation.price(review, read: read) }) {
                case .success(let prepared):
                    if let prepared {
                        Text.shell("Investment holding")
                        Text(verbatim: NativeNameMask.name(prepared.original.asset.definition.name, hidden: hidden))
                        NativeInvestmentPriceComparison(prepared: prepared, locale: locale)
                    } else {
                        assetQuoteFacts(value)
                    }
                case .failure: Text.shell("Unavailable")
                }
            } else {
                Text.shell("Unavailable")
            }
        }

        @ViewBuilder func name(_ value: String) -> some View {
            if hidden { Text.shell("Amounts are hidden") } else { Text(verbatim: value) }
        }
        @ViewBuilder func capitalMoney(_ value: Money) -> some View {
            if hidden {
                Text.shell("Amounts are hidden")
            } else {
                Text(verbatim: Localizer(locale: locale).capitalAmount(value)).monospacedDigit()
            }
        }

        var recoveredOpening: NativeInvestmentOpeningPrepared? {
            guard let read = ledger.financialRead else { return nil }
            return NativeInvestmentRetainedPreparation.openingIfAvailable(review, read: read)
        }
        var recoveredTrade: NativeInvestmentTradePrepared? {
            guard let read = ledger.financialRead else { return nil }
            return NativeInvestmentRetainedPreparation.tradeIfAvailable(review, read: read)
        }
        @ViewBuilder func opening() -> some View {
            if let value = recoveredOpening {
                NativeInvestmentOpeningFacts(
                    value: value,
                    originalAccount: value.review.source.position.account.flatMap { reference in
                        ledger.book?.accounts.first { $0.id == reference.id }
                    }, locale: locale, spaceName: shell.capturedSpace.name)
            } else {
                Text.shell("Unavailable")
            }
        }
        var recoveredReversal: NativeInvestmentReversalPrepared? {
            guard let read = ledger.financialRead else { return nil }
            return NativeInvestmentReversalPreparation.retainedIfAvailable(review, read: read)
        }
        @ViewBuilder func investmentAction(_ operation: LedgerCommandOperation) -> some View {
            if case .reviewedInvestmentActionReversal = operation { actionReversal() } else { recordedAction() }
        }
        @ViewBuilder func recordedAction() -> some View {
            if let read = ledger.financialRead,
                let value = NativeInvestmentActionPreparation.retainedIfAvailable(review, read: read)
            {
                NativeInvestmentActionFacts(value: value, locale: locale)
            } else {
                Text.shell("Unavailable")
            }
        }
        @ViewBuilder func actionReversal() -> some View {
            if let read = ledger.financialRead,
                let value = NativeActionReversalPreparation.retainedIfAvailable(review, read: read)
            {
                NativeActionReversalFacts(value: value, locale: locale)
            } else {
                Text.shell("Unavailable")
            }
        }
        @ViewBuilder func reversal() -> some View {
            if let value = recoveredReversal {
                NativeInvestmentReversalFacts(value: value, locale: locale)
            } else {
                Text.shell("Unavailable")
            }
        }
        @ViewBuilder func trade() -> some View {
            if let value = recoveredTrade {
                NativeInvestmentTradeFacts(value: value, locale: locale, spaceName: shell.capturedSpace.name)
            } else {
                Text.shell("Unavailable")
            }
        }
    }
#endif
