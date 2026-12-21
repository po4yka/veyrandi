#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeWorkComparisonLink: View {
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(ShellState.self) private var shell

        var body: some View {
            if content != nil, !shell.capturedSpace.isPersonal {
                NativeWorkComparisonRow()
            }
        }
    }

    struct NativeWorkComparisonRow: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOwnLifeSession) private var own
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            NavigationLink(value: ledger.spaceID.overviewRoute(in: .planning, .workInsight)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text.shell("Work-time comparison")
                    detail.font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.planning.workComparison.detail")
                }
            }
            .accessibilityIdentifier("native.planning.workComparison")
        }

        @ViewBuilder private var detail: some View {
            let state = NativeWorkComparisonState(
                content: content, life: life, own: own, ledger: ledger,
                rates: currency?.value?.activeRates ?? [], referenceDate: referenceDate)
            if hidden {
                Text.shell("Amounts are hidden")
            } else if let hours = state.hours {
                let value = hours.value.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...2)))
                Text.shell("Work hours: \(state.isApproximate ? "≈\u{00A0}" + value : value)")
            } else if let gap = state.gap {
                Text.shell(NativeWorkComparisonState.text(gap))
            } else {
                Text.shell("The work equivalent is incomplete. Check the inputs and exchange rates.")
            }
        }
    }
#endif

#if os(iOS)
    struct NativePlanningEmptyDecisions: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.nativeOverviewContentSession) private var content

        var body: some View {
            Section {
                NativePlanningNoBudget()
                if purchases != nil {
                    NavigationLink(
                        value: ShellRoute.purchaseDecisions(root: .planning, spaceID: ledger.spaceID.rawValue)
                    ) {
                        Text.shell("Purchase decisions")
                    }
                    .accessibilityIdentifier("native.purchases.open")
                }
                if content != nil { NativeWorkComparisonRow() }
            }
        }
    }
#endif
