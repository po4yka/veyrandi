#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeJobToolRow: View {
        let job: NativeJob
        let today: FinancialDate?
        let memory: NativeLifeToolMemory
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.calendar) private var calendar

        var body: some View {
            NativeLifeToolRow(
                id: job.id.rawValue, name: job.name, archived: job.archived, state: state,
                drawing: today.map { NativeRosterDrawing(job, today: $0, calendar: calendar) }, memory: memory)
        }

        private var state: FigureWords? {
            guard let today, let read = ledger.financialRead,
                let hours = NativeRosterDrawing.hours(job, read: read, today: today)
            else { return nil }
            let text = Localizer(locale: locale)
            let period = text("Last 7 days")
            let number = NativeLifeFormat.hours(hours, locale: locale)
            return FigureWords(
                shown: period + " \u{00B7} " + text("\(number) h"), spoken: period + ", " + text("\(number) hours"))
        }
    }
#endif
