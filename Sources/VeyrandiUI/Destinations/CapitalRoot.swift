#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Capital owners use the same accepted ledger and command recovery boundary as accounts.
    struct CapitalRoot: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var creating = false
        var body: some View {
            NativeAccountList(root: .capital) {
                Section {
                    Button {
                        creating = true
                    } label: {
                        Text.shell("New debt")
                    }
                    .disabled(ledger.financialRead == nil).accessibilityIdentifier("native.debt.new")
                    ForEach(ledger.book?.capital.debts ?? [], id: \.debt.id) { plan in
                        NavigationLink {
                            NativeDebtDetail(debtID: plan.debt.id)
                        } label: {
                            Text(
                                verbatim: hidden
                                    ? String(localized: "Debt", bundle: .module) : plan.debt.definition.name)
                        }
                        .accessibilityIdentifier("native.debt.row.\(plan.debt.id.rawValue.uuidString)")
                    }
                } header: {
                    Text.shell("Personal debts")
                }
            }
            .rootChrome(for: .capital)
            .sheet(isPresented: $creating) {
                if let opened = NativeFinancialDay.current() {
                    NativeDebtForm(input: .init(spaceID: ledger.spaceID, opened: opened), locale: locale)
                } else {
                    Text.shell("Unavailable")
                }
            }
        }
    }
#endif
