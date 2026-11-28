#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeJobForm: View {
        let session: NativeLifeSession
        let existing: NativeJob?
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.dismiss) private var dismiss
        @State private var name = ""
        @State private var currency: Currency?
        @State private var error: LocalizedStringKey?

        var body: some View {
            NativeLifeFormFrame(
                title: existing == nil ? "New job" : "Edit job", session: session, error: error,
                identifier: "native.life.job.save", save: save
            ) {
                TextField(text: $name) { Text.shell("Job name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.life.job.name")
                if existing == nil {
                    NativeLifeCurrencyPicker(currency: $currency, fallback: currencySession?.value?.reportingCurrency)
                }
            }
            .onAppear { name = existing?.name ?? name }
        }

        private func save() async {
            guard let valid = NativeLifeFormat.name(name) else {
                error = "Enter a name of up to 80 characters."
                return
            }
            let saved = await session.update { book in
                if let existing, let index = book.jobs.firstIndex(where: { $0.id == existing.id }) {
                    book.jobs[index].name = valid
                } else {
                    guard let currency else { throw DomainValidationError.missingReference("currency") }
                    book.jobs.append(.init(name: valid, currency: currency, createdAt: Date()))
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }

    enum NativePayKind: String, CaseIterable, Identifiable {
        case hourly, fixed, piece
        var id: String { rawValue }
        var title: LocalizedStringKey {
            switch self {
            case .hourly: "Hourly"
            case .fixed: "Fixed period"
            case .piece: "Piece rate"
            }
        }
    }

    struct NativeJobTermsForm: View {
        let session: NativeLifeSession
        let job: NativeJob
        let existing: NativeJobTerms?
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @State private var kind = NativePayKind.hourly
        @State private var amount = ""
        @State private var unitName = ""
        @State private var starts = Date()
        @State private var overtime = ""
        @State private var deduction = ""
        @State private var referenceHours = ""
        @State private var error: LocalizedStringKey?

        var body: some View {
            NativeLifeFormFrame(
                title: existing == nil ? "Add pay terms" : "Edit pay terms", session: session, error: error,
                identifier: "native.life.terms.save", save: save
            ) {
                Picker(selection: $kind) {
                    ForEach(NativePayKind.allCases) { Text.shell($0.title).tag($0) }
                } label: {
                    Text.shell("Pay basis")
                }
                .accessibilityIdentifier("native.life.terms.basis")
                NativeLifeAmountField(title: "Pay amount", text: $amount, identifier: "native.life.terms.amount")
                DatePicker(selection: $starts, displayedComponents: .date) { Text.shell("Starts") }
                    .accessibilityIdentifier("native.life.terms.starts")
                if kind == .piece {
                    TextField(text: $unitName) { Text.shell("Piece name").foregroundStyle(Lumen.secondaryInk) }
                        .accessibilityIdentifier("native.life.terms.unit")
                }
                if kind == .hourly {
                    TextField(text: $overtime) { Text.shell("Overtime multiplier").foregroundStyle(Lumen.secondaryInk) }
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("native.life.terms.overtime")
                } else {
                    TextField(text: $referenceHours) {
                        Text.shell(kind == .fixed ? "Hours in one period" : "Hours for one piece").foregroundStyle(
                            Lumen.secondaryInk)
                    }
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("native.life.terms.reference")
                }
                TextField(text: $deduction) { Text.shell("Deductions, percent").foregroundStyle(Lumen.secondaryInk) }
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("native.life.terms.deduction")
            }
            .onAppear(perform: fill)
        }

        private func fill() {
            guard let existing else {
                starts = NativeFinancialDay.current(referenceDate).flatMap(NativeFinancialDay.display) ?? starts
                return
            }
            starts = NativeFinancialDay.display(existing.starts) ?? starts
            let money: Money
            switch existing.definition.basis {
            case .hourly(let rate): kind = .hourly; money = rate
            case .fixed(let rate): kind = .fixed; money = rate
            case .piece(let rate, let name): kind = .piece; money = rate; unitName = name
            }
            amount = NativeLifeFormat.input(money, locale: locale)
            overtime = NativeLifeFormat.decimal(existing.definition.adjustments.overtimeMultiplier, locale: locale)
            let percent = NativeLifeFormat.scaled(existing.definition.adjustments.userDeductionRate, times: 100)
            deduction = percent.map { NativeLifeFormat.decimal($0, locale: locale) } ?? ""
            referenceHours = existing.referenceHours.map { NativeLifeFormat.decimal($0, locale: locale) } ?? ""
        }

        private func definition() -> (PayDefinition, ExactDecimal?)? {
            guard let money = LocalizedMoneyInput.money(amount, currency: job.currency, locale: locale),
                money.isPositive
            else {
                error = "Enter an amount."
                return nil
            }
            guard let multiplier = NativeLifeFormat.parseDecimal(overtime, locale: locale, empty: .one),
                let percent = NativeLifeFormat.parseDecimal(deduction, locale: locale, empty: .zero),
                let rate = NativeLifeFormat.scaled(percent, over: 100)
            else {
                error = "Enter a deduction from 0 to 100 and an overtime multiplier of at least 1."
                return nil
            }
            let adjustments: PayAdjustments
            do {
                adjustments = try PayAdjustments(
                    overtimeMultiplier: kind == .hourly ? multiplier : .one, userDeductionRate: rate)
            } catch {
                self.error = "Enter a deduction from 0 to 100 and an overtime multiplier of at least 1."
                return nil
            }
            let basis: PayBasis
            switch kind {
            case .hourly: basis = .hourly(money)
            case .fixed: basis = .fixed(money)
            case .piece:
                guard let name = NativeLifeFormat.name(unitName) else {
                    error = "Enter a name of up to 80 characters."
                    return nil
                }
                basis = .piece(money, unitName: name)
            }
            guard let hours = NativeLifeFormat.parseOptionalDecimal(referenceHours, locale: locale),
                hours?.isPositive ?? true
            else {
                error = "Enter hours of more than zero."
                return nil
            }
            do {
                return (try PayDefinition(basis: basis, adjustments: adjustments), kind == .hourly ? nil : hours)
            } catch {
                self.error = "Enter hours of more than zero."
                return nil
            }
        }

        private func save() async {
            guard let (made, hours) = definition() else { return }
            guard let day = NativeFinancialDay.from(starts) else { return }
            let terms = NativeJobTerms(
                id: existing?.id ?? .init(), starts: day, definition: made, referenceHours: hours)
            var trial = job
            trial.terms.removeAll { $0.id == terms.id }
            trial.terms.append(terms)
            trial.terms.sort { $0.starts < $1.starts }
            do {
                try NativeLifeBook(jobs: [trial]).validate()
            } catch {
                self.error = "Existing shifts do not fit these terms."
                return
            }
            let saved = await session.update { try $0.saveTerms(terms, jobID: job.id) }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }

    struct NativeShiftForm: View {
        let session: NativeLifeSession
        let job: NativeJob
        let existing: NativeShift?
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @State private var start = Date()
        @State private var end = Date()
        @State private var breakMinutes = ""
        @State private var overtimeHours = ""
        @State private var quantity = ""
        @State private var error: LocalizedStringKey?

        private var basis: PayBasis? {
            NativeFinancialDay.from(start).flatMap { job.terms(on: $0) }?.definition.basis
        }

        var body: some View {
            NativeLifeFormFrame(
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
                .keyboardType(.decimalPad)
                .accessibilityIdentifier("native.life.shift.break")
                switch basis {
                case .hourly, nil:
                    TextField(text: $overtimeHours) {
                        Text.shell("Overtime, hours").foregroundStyle(Lumen.secondaryInk)
                    }
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("native.life.shift.overtime")
                case .fixed:
                    TextField(text: $quantity) { Text.shell("Fixed periods").foregroundStyle(Lumen.secondaryInk) }
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("native.life.shift.periods")
                case .piece:
                    TextField(text: $quantity) { Text.shell("Piece count").foregroundStyle(Lumen.secondaryInk) }
                        .keyboardType(.decimalPad)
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
            .onAppear(perform: fill)
        }

        private func fill() {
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
                unpaidBreakSeconds: NSDecimalNumber(decimal: minutes.decimalValue).doubleValue * 60)
            switch basis {
            case .hourly, nil: details.overtimeSeconds = seconds
            case .fixed: details.fixedPeriods = stated
            case .piece: details.pieces = stated
            }
            return details
        }

        private func save() async {
            guard let details = details() else { return }
            if let problem = NativeWorkRecords.problem(details, in: job, replacing: existing?.id) {
                error = Self.text(problem)
                return
            }
            let saved = await session.update { book in
                if let existing {
                    try book.correctShift(existing.id, details: details, jobID: job.id, at: Date())
                } else {
                    try book.recordShift(details, jobID: job.id)
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }

        private static func text(_ problem: NativeShiftProblem) -> LocalizedStringKey {
            switch problem {
            case .span: "The end must be after the start."
            case .unpaidBreak: "The unpaid break is longer than the shift."
            case .noTerms: "No pay terms apply on this day."
            case .quantities: "Enter the quantity this pay basis uses."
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
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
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
                        Text.shell("Could not save").foregroundStyle(Color("OverviewNegative", bundle: .module))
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
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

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
            guard let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) else { return [] }
            return NativeWorkRecords.receiptSources(for: job, in: book, today: today)
        }
    }
#endif
