import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacOverview: View {
    let book: LedgerBook
    let unit: AccountUnit
    let account: Account
    @Binding var showingHistory: Bool

    var body: some View {
        TimelineView(.everyMinute) { context in
            VStack(alignment: .leading, spacing: 12) {
                Text(account.name).font(.title2)
                Text(context.date, format: .dateTime.day().month(.wide).year())
                    .foregroundStyle(.secondary)
                if let amount = anchoredBalance(book, unit: unit, at: context.date) {
                    LumenMoneyText(money: amount, size: .hero)
                        .accessibilityIdentifier("accountBalance")
                } else {
                    Text("Balance unavailable")
                }
                if !book.events.contains(where: { $0.metadata.state.hasFinancialEffect }) {
                    Button("Import history…") { showingHistory = true }
                        .padding(.top, 16)
                        .accessibilityIdentifier("historyOffer")
                }
            }
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .navigationTitle("Overview")
    }

    private func anchoredBalance(_ book: LedgerBook, unit: AccountUnit, at date: Date) -> Money? {
        do {
            guard let day = try DomainTimeZone.day(of: date, in: TimeZone.current) else { return nil }
            let balance = try book.balance(for: .init(spaceID: book.spaceID, id: unit.id), asOf: day)
            guard case .anchored(let amount) = balance.basis else { return nil }
            return amount
        } catch {
            NativeFailureLog.record("mac overview balance", error)
            return nil
        }
    }

}

struct MacMoneyText: View {
    let money: Money

    var body: some View { LumenMoneyText(money: money, size: .row) }
}
