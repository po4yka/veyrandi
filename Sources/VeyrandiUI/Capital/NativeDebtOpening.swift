#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeDebtOpening: View {
        let principal: Money
        let input: NativeDebtInput
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private func openingAmount(_ fees: Money) -> Money? {
            do { return try principal.adding(fees) } catch { return nil }
        }

        var body: some View {
            let fees = input.policy?.initialFees ?? Money(.zero, currency: principal.currency)
            if !fees.isNegative, let total = openingAmount(fees) {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        NativeDebtAmountRow("Opening amount", total, id: "native.debt.opening")
                            .fontWeight(.medium)
                        let share = NativeChartValue.plotted(principal) / NativeChartValue.plotted(total)
                        GeometryReader { bounds in
                            Capsule().fill(.secondary)
                                .overlay(alignment: .leading) {
                                    Rectangle().fill(Lumen.secondaryInk).frame(width: share * bounds.size.width)
                                }
                                .clipShape(.capsule)
                                .animation(reduceMotion ? nil : Motion.settle(), value: share)
                        }
                        .frame(height: 6)
                        .accessibilityHidden(true)
                        NativeDebtAmountRow("Debt amount", principal)
                        NativeDebtAmountRow("Opening fees", fees)
                        if input.policy?.accrual == .datedTerms {
                            if !input.hasRateHistory, let rate = input.annualRate {
                                NativeDebtRateRow(rate: rate)
                            }
                        } else {
                            Text.shell("Interest-free").foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                }
            }
        }
    }
#endif
