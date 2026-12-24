#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeShiftForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        let session: NativeLifeSession
        let job: NativeJob
        let existing: NativeShift?
        @Environment(\.locale) var locale
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.dismiss) var dismiss
        @State private var start: Date
        @State private var end: Date
        @State private var breakMinutes = ""
        @State private var overtimeHours = ""
        @State private var quantity = ""
        @State var error: String.LocalizationValue?

        var basis: PayBasis? {
            NativeFinancialDay.from(start).flatMap { job.terms(on: $0) }?.definition.basis
        }

        init(session: NativeLifeSession, job: NativeJob, existing: NativeShift?, now: Date) {
            self.session = session
            self.job = job
            self.existing = existing
            _start = State(initialValue: now)
            _end = State(initialValue: now)
        }

        private func draftValues() -> [AnyHashable] {
            [start, end, breakMinutes, overtimeHours, quantity]
        }

        var body: some View {
            NativeLifeFormFrame(
                draft: draftValues, prepare: fill,
                title: existing == nil ? "Add shift" : "Correct shift", session: session, error: error,
                identifier: "native.life.shift.save", save: save
            ) {
                DatePicker(selection: $start) { Text.shell("Starts") }
                    .accessibilityIdentifier("native.life.shift.start")
                DatePicker(selection: $end) { Text.shell("Ends") }
                    .accessibilityIdentifier("native.life.shift.end")
                TextField(text: $breakMinutes) {
                    Text.shell("Unpaid break, minutes").foregroundStyle(Lumen.secondaryInk)
                }
                .fieldKeyboard(.decimalPad)
                .accessibilityIdentifier("native.life.shift.break")
                switch basis {
                case .hourly, nil:
                    TextField(text: $overtimeHours) {
                        Text.shell("Overtime, hours").foregroundStyle(Lumen.secondaryInk)
                    }
                    .fieldKeyboard(.decimalPad)
                    .accessibilityIdentifier("native.life.shift.overtime")
                case .fixed:
                    TextField(text: $quantity) { Text.shell("Pay periods").foregroundStyle(Lumen.secondaryInk) }
                        .fieldKeyboard(.decimalPad)
                        .accessibilityIdentifier("native.life.shift.periods")
                case .piece:
                    TextField(text: $quantity) { Text.shell("Pieces made").foregroundStyle(Lumen.secondaryInk) }
                        .fieldKeyboard(.decimalPad)
                        .accessibilityIdentifier("native.life.shift.pieces")
                }
                if let earlier = existing?.corrections, !earlier.isEmpty {
                    Section {
                        ForEach(earlier.reversed(), id: \.self) { correction in
                            Text(verbatim: NativeWorkText.span(correction.previous))
                                .accessibilityIdentifier("native.life.shift.earlier")
                        }
                    } header: {
                        Text.shell("Earlier values")
                    }
                }
            }
        }

        func fill() {
            guard let details = existing?.details else {
                start = referenceDate ?? start
                end = start.addingTimeInterval(8 * 3600)
                return
            }
            start = details.startedAt
            end = details.endedAt
            if details.unpaidBreakSeconds > 0 {
                breakMinutes = (details.unpaidBreakSeconds / 60).formatted(.number.locale(locale).grouping(.never))
            }
            let hours = NativeLifeFormat.scaled(details.overtimeSeconds, over: 3600)
            if details.overtimeSeconds.isPositive, let hours {
                overtimeHours = NativeLifeFormat.decimal(hours, locale: locale)
            }
            let stated = details.pieces.isPositive ? details.pieces : details.fixedPeriods
            if stated.isPositive { quantity = NativeLifeFormat.decimal(stated, locale: locale) }
        }

        private func details() -> NativeShiftDetails? {
            guard let day = NativeFinancialDay.from(start),
                let minutes = NativeLifeFormat.parseDecimal(breakMinutes, locale: locale, empty: .zero),
                let overtime = NativeLifeFormat.parseDecimal(overtimeHours, locale: locale, empty: .zero),
                let seconds = NativeLifeFormat.scaled(overtime, times: 3600),
                let stated = NativeLifeFormat.parseDecimal(quantity, locale: locale, empty: .zero)
            else {
                error = "Enter numbers of zero or more."
                return nil
            }
            var details = NativeShiftDetails(
                day: day, startedAt: start, endedAt: end,
                unpaidBreakSeconds: NativeShiftDetails.seconds(minutes: minutes))
            switch basis {
            case .hourly, nil: details.overtimeSeconds = seconds
            case .fixed: details.fixedPeriods = stated
            case .piece: details.pieces = stated
            }
            return details
        }

        func save() async {
            guard let details = details() else { return }
            if let problem = NativeWorkRecords.problem(details, in: job, replacing: existing?.id) {
                error = Self.text(problem)
                return
            }
            let saved = await session.update { book in
                if let existing {
                    try book.correctShift(existing.id, details: details, jobID: job.id, at: ledger.now())
                } else {
                    try book.recordShift(details, jobID: job.id)
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }

        static func text(_ problem: NativeShiftProblem) -> String.LocalizationValue {
            switch problem {
            case .span: "The end must be after the start."
            case .unpaidBreak: "The unpaid break is longer than the shift."
            case .noTerms: "No pay terms apply on this day."
            case .quantities: "Enter the quantity for this pay type."
            case .overtime: "Overtime is longer than the paid time."
            case .overlap: "This shift overlaps another shift of this job."
            }
        }
    }

    struct NativeLifeSourcePicker: View {
        let title: LocalizedStringKey
        let empty: LocalizedStringKey
        let sources: [NativeSourceRecords.Source]
        let pick: (NativeSourceRecords.Source) async -> Bool
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) var dismiss
        @State private var failed = false

        var body: some View {
            NavigationStack {
                LumenList {
                    if sources.isEmpty { Text.shell(empty) }
                    ForEach(sources) { source in
                        Button {
                            Task {
                                if await pick(source) { dismiss() } else { failed = true }
                            }
                        } label: {
                            Text(
                                verbatim: NativeWorkText.source(
                                    .init(event: source.event.id, component: source.component.id),
                                    book: ledger.book,
                                    hidden: hidden, locale: locale)
                            )
                            .frame(minHeight: 44, alignment: .leading)
                        }
                        .foregroundStyle(.primary)
                        .accessibilityIdentifier("native.life.source.row")
                    }
                    if failed {
                        Text.shell("Could not save").foregroundStyle(Color("OverviewNegative", bundle: .presentation))
                    }
                }
                .navigationTitle(Text.shell(title))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                }
            }
        }
    }

    struct NativeJobReceiptPicker: View {
        let session: NativeLifeSession
        let job: NativeJob
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) var referenceDate

        var body: some View {
            NativeLifeSourcePicker(
                title: "Link income record", empty: "No income records in this currency.",
                sources: sources
            ) { source in
                await session.update {
                    try $0.linkReceipt(.init(event: source.event.id, component: source.component.id), jobID: job.id)
                }
            }
        }

        private var sources: [NativeSourceRecords.Source] {
            guard let book = ledger.book, let life = session.book, let today = ledger.financialDay(referenceDate)
            else { return [] }
            return NativeWorkRecords.receiptSources(for: job, among: life.jobs, in: book, today: today)
        }
    }
#endif
