import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct MacWidgetPublication: ViewModifier {
    let ledger: MacLedger
    let locked: Bool
    let masked: Bool
    var bookWindow = false
    @State private var window = UUID()
    @Environment(\.locale) private var locale
    @AppStorage(VeyrandiMacApp.setting("macWidgets")) private var enabled = false

    @AppStorage(VeyrandiMacApp.setting("macShortcuts")) private var shortcuts = false

    func body(content: Content) -> some View {
        content.background {
            if MacWidgetPublisher.liveContainer != nil || (bookWindow && MacShortcutPublisher.isAvailable) {
                TimelineView(.everyMinute) { tick in
                    let source = input(tick.date)
                    let permitted = shortcuts && !masked && ledger.canWrite
                    Color.clear
                        .onChange(of: enabled ? source : nil, initial: true) { _, value in
                            MacWidgetPublisher.shared.update(value, read: ledger.read)
                        }
                        .onChange(of: permitted ? source : nil, initial: true) { _, value in
                            if bookWindow {
                                MacShortcutPublisher.shared.update(value, read: ledger.read, window: window)
                            }
                        }
                        .onDisappear {
                            if bookWindow { MacShortcutPublisher.shared.close(window) }
                        }
                }
            }
        }
    }

    private func input(_ now: Date) -> MacWidgetPublisher.Source? {
        guard !locked, !ledger.bookReadFailed, !ledger.currencyFailed, !ledger.dashboardFailed,
            let read = ledger.read, let currency = ledger.currencies, let day = MacFinancialDateText.localDay(now),
            let book = ledger.books.first(where: { $0.spaceID == read.basis.spaceID })
        else { return nil }
        return .init(
            basis: read.basis, name: book.name, currency: currency, overview: ledger.dashboard, today: day,
            locale: locale, timeZone: .current, masked: masked)
    }
}
