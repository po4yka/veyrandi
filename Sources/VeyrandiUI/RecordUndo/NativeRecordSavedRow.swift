#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeRecordSavedRow: View {
        let event: LedgerEvent
        @Environment(ShellState.self) private var shell: ShellState?

        var body: some View {
            Button {
                shell?.showRecords(on: event.dates.financialDate)
            } label: {
                NativeTransactionRow(event: event, showsAccount: false)
                    .padding(.vertical, 4)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text.shell("Shows the record in Transactions"))
        }
    }
#endif
