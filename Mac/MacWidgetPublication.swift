import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct MacWidgetPublication: ViewModifier {
    let ledger: MacLedger
    let locked: Bool
    let masked: Bool
    @Environment(\.locale) private var locale
    @AppStorage(VeyrandiMacApp.setting("macWidgets")) private var enabled = false

    func body(content: Content) -> some View {
        content.background {
            if MacWidgetPublisher.liveContainer != nil {
                TimelineView(.everyMinute) { tick in
                    Color.clear.onChange(of: input(tick.date), initial: true) { _, value in
                        MacWidgetPublisher.shared.update(value, read: ledger.read)
                    }
                }
            }
        }
    }

    private func input(_ now: Date) -> MacWidgetPublisher.Source? {
        guard enabled, !locked, !ledger.bookReadFailed, !ledger.currencyFailed, !ledger.dashboardFailed,
            let read = ledger.read, let currency = ledger.currencies, let day = MacFinancialDateText.localDay(now),
            let book = ledger.books.first(where: { $0.spaceID == read.basis.spaceID })
        else { return nil }
        return .init(
            basis: read.basis, name: book.name, currency: currency, overview: ledger.dashboard, today: day,
            locale: locale, timeZone: .current, masked: masked)
    }
}
