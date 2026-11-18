#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The linked position account of a holding, and the choice to count it in net worth or leave it out.
    /// Records, cost and cash stay as entered.
    struct NativeHoldingInclusionToggle: View {
        let source: InvestmentHoldingPlan
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var failed = false

        var body: some View {
            LabeledContent {
                Text(verbatim: linkedAccountName).foregroundStyle(Color.primary)
            } label: {
                Text.shell("Linked position account")
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier("native.investment.linkedAccount")
            Toggle(
                isOn: .init(
                    get: { source.position.includedInNetWorth },
                    set: { value in Task { await save(value) } })
            ) {
                Text.shell("Include in net worth")
            }
            .disabled(ledger.isSaving || ledger.isLoading || !source.position.metadata.state.isActive)
            .accessibilityIdentifier("native.investment.included")
            if failed {
                Text.shell("Changes were not saved").accessibilityIdentifier("native.investment.included.failure")
            }
        }

        private var linkedAccountName: String {
            let text = Localizer(locale: locale)
            guard let linked = source.position.account else { return text("Not linked to an account") }
            if hidden { return text("Account") }
            return ledger.book?.accounts.first { $0.id == linked.id }?.name ?? text("Unavailable")
        }

        private func save(_ included: Bool) async {
            guard let read = ledger.financialRead else { failed = true; return }
            let instant = NativeFinancialDay.instant(referenceDate)
            do {
                let prepared = try NativeHoldingInclusionPreparation.prepare(
                    position: source.position.id, included: included, read: read, deviceID: ledger.deviceID,
                    operationID: UUID(), at: instant)
                failed = await !ledger.commitOnce(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
            } catch {
                failed = true
            }
        }
    }
#endif
