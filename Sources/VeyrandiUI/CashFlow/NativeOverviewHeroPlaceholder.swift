#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeOverviewHeroPlaceholder: View {
        let month: Date
        let lead: DashboardBlock?
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(\.nativeOverviewOpensWithCashFlow) private var opensWithCashFlow

        var body: some View {
            if lead.map({ $0.kind == .cashFlow }) ?? opensWithCashFlow {
                NativeOverviewHero(
                    summary: .loading(month: month, hidden: amountsHidden), snapshot: nil, surface: .lead,
                    simple: false, onIntent: { _ in }
                )
                .disabled(true)
                .accessibilityRepresentation {
                    ProgressView().accessibilityIdentifier("native.overview.loading")
                }
            }
        }
    }
#endif
