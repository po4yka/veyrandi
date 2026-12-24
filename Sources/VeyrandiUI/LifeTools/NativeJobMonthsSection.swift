#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeJobMonthsSection: View {
        let job: NativeJob
        let today: FinancialDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @State private var showsAll = false

        private static let shownCount = 3

        var body: some View {
            let months = ledger.financialRead.map { NativeWorkRecords.months(job, read: $0, cutoff: today) } ?? []
            let visible = showsAll ? months : Array(months.prefix(Self.shownCount))
            ForEach(visible) { month in
                Section {
                    NativeLifeMoneyRow(
                        title: "Estimate", value: month.estimate, identifier: "native.life.job.month.estimate",
                        estimated: true)
                    NativeLifeMoneyRow(
                        title: "Received", value: month.received, identifier: "native.life.job.month.received")
                    NativeLifeMoneyRow(
                        title: "Difference", value: month.difference, identifier: "native.life.job.month.difference",
                        estimated: true)
                } header: {
                    Text(verbatim: Localizer(locale: locale).sentence(title(month)))
                }
            }
            if months.count > visible.count {
                Section {
                    Button {
                        showsAll = true
                    } label: {
                        Text.shell("Show older months")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.life.job.month.older")
                }
            }
        }

        private func title(_ month: NativeWorkMonth) -> String {
            var calendar = Calendar(identifier: .gregorian)
            let zone = TimeZone(secondsFromGMT: 0) ?? .gmt
            calendar.timeZone = zone
            guard let date = calendar.date(from: DateComponents(year: month.year, month: month.month, day: 1)) else {
                return ""
            }
            return date.formatted(
                Date.FormatStyle(locale: locale, calendar: calendar, timeZone: zone).month(.wide).year())
        }
    }
#endif
