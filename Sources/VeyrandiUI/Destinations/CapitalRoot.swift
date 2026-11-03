#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Capital owners use the same accepted ledger and command recovery boundary as accounts.
    struct CapitalRoot: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var creating = false
        @State private var investmentRoute: InvestmentRoute?
        private struct InvestmentRoute: Identifiable {
            let id = UUID()
            let input: NativeInvestmentInput
        }
        var body: some View {
            NativeAccountList(root: .capital) {
                Section {
                    Button {
                        creating = true
                    } label: {
                        Text.shell("New debt")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(ledger.financialRead == nil).accessibilityIdentifier("native.debt.new")
                    ForEach(ledger.book?.capital.debts ?? [], id: \.debt.id) { plan in
                        NavigationLink(
                            value: ShellRoute.debt(
                                root: .capital, spaceID: ledger.spaceID.rawValue, debtID: plan.debt.id.rawValue)
                        ) {
                            Text(
                                verbatim: hidden
                                    ? Localizer(locale: locale)("Debt") : plan.debt.definition.name)
                        }
                        .accessibilityIdentifier("native.debt.row.\(plan.debt.id.rawValue.uuidString)")
                    }
                } header: {
                    Text.shell("Personal debts")
                }
                investmentSection
                NativeLifeToolsLink(root: .capital)
            }
            .rootChrome(for: .capital)
            .sheet(item: $investmentRoute) { route in NativeInvestmentForm(input: route.input, locale: locale) }
            .sheet(isPresented: $creating) {
                if let opened = NativeFinancialDay.current(referenceDate) {
                    NativeDebtForm(input: .init(spaceID: ledger.spaceID, opened: opened), locale: locale)
                } else {
                    Text.shell("Unavailable")
                }
            }
        }
        private var investmentSection: some View {
            Section {
                Button {
                    if let read = ledger.financialRead, let cutoff = NativeFinancialDay.current(referenceDate) {
                        investmentRoute = .init(input: .init(spaceID: read.basis.spaceID, cutoff: cutoff))
                    }
                } label: {
                    Text.shell("New investment holding")
                }
                .buttonStyle(.actionCapsule)
                .disabled(ledger.financialRead == nil).accessibilityIdentifier("native.investment.new")
                ForEach(ledger.book?.capital.holdings ?? [], id: \.position.id) { holding in
                    NavigationLink(
                        value: ShellRoute.investment(
                            root: .capital, spaceID: ledger.spaceID.rawValue, positionID: holding.position.id.rawValue)
                    ) {
                        Text(
                            verbatim: hidden
                                ? Localizer(locale: locale)("Investment holding")
                                : ledger.book?.capital.assets.first { $0.asset.id == holding.position.asset.id }?
                                    .asset.definition.name
                                    ?? Localizer(locale: locale)("Unavailable"))
                    }
                    .accessibilityIdentifier("native.investment.row.\(holding.position.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Investment holdings")
            }
        }
    }
#endif
