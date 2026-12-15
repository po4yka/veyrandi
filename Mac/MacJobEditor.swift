import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacJobEdit: Identifiable {
    enum Entry {
        case pay(NativeJobTerms?)
        case shift(NativeShift?)
    }
    let id = UUID()
    let life: MacLife
    let job: NativeJob
    let entry: Entry
}

struct MacJobEditor: View {
    let ledger: MacLedger
    let edit: MacJobEdit
    let request: MacReport.Request
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var start = Date()
    @State private var end = Date()
    @State private var basis = 0
    @State private var rate = ""
    @State private var unit = ""
    @State private var hours = ""
    @State private var overtime = ""
    @State private var deduction = ""
    @State private var unpaid = ""
    @State private var quantity = ""
    @State private var problem: LocalizedStringKey?
    @State private var saving = false
    @State private var loaded = false
    private var input: MacLifeInput { .init(locale: locale) }

    var body: some View {
        VStack {
            Form {
                switch edit.entry {
                case .pay: terms
                case .shift: shift
                }
            }.formStyle(.grouped)
            if let problem { Text(problem) }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") { Task { await save() } }.keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("jobSave")
            }.padding()
        }.frame(width: 450, height: 390).disabled(saving).interactiveDismissDisabled(saving)
            .onAppear { if !loaded { load(); loaded = true } }
    }

    @ViewBuilder private var terms: some View {
        DatePicker("Starts", selection: $start, displayedComponents: .date)
        Picker("Pay basis", selection: $basis) {
            Text("Hourly").tag(0)
            Text("Fixed period").tag(1)
            Text("Piece rate").tag(2)
        }
        HStack {
            TextField("Amount", text: $rate).accessibilityIdentifier("jobRate")
            Text(verbatim: edit.job.currency.code)
        }
        if basis == 2 { TextField("Unit", text: $unit) }
        if basis == 0 {
            TextField("Overtime multiplier", text: $overtime)
        } else {
            TextField(basis == 1 ? "Hours in one period" : "Hours for one piece", text: $hours)
        }
        TextField("Deduction, %", text: $deduction)
    }

    @ViewBuilder private var shift: some View {
        DatePicker("Starts", selection: $start)
        DatePicker("Ends", selection: $end)
        TextField("Unpaid break, minutes", text: $unpaid)
        if let day = MacFinancialDateText.localDay(start), let terms = edit.job.terms(on: day) {
            switch terms.definition.basis {
            case .hourly: TextField("Overtime hours", text: $overtime)
            case .fixed: TextField("Periods", text: $quantity)
            case .piece: TextField("Quantity", text: $quantity)
            }
        } else {
            Text("No pay terms apply on this day.")
        }
    }

    private func load() {
        switch edit.entry {
        case .pay(let term):
            start = MacWorkDraft.date(term?.starts ?? request.today) ?? Date()
            guard let term else { return }
            let money: Money
            switch term.definition.basis {
            case .hourly(let value): money = value
            case .fixed(let value): basis = 1; money = value
            case .piece(let value, let name): basis = 2; money = value; unit = name
            }
            rate = input.text(money.amount)
            hours = input.text(term.referenceHours)
            overtime = input.text(term.definition.adjustments.overtimeMultiplier)
            deduction = input.text(
                term.definition.adjustments.userDeductionRate.scaledIfRepresentable(times: 100, over: 1))
        case .shift(let existing):
            guard let details = existing?.details else {
                start = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: start) ?? start
                end = start.addingTimeInterval(8 * 3600)
                return
            }
            start = details.startedAt
            end = details.endedAt
            unpaid = (details.unpaidBreakSeconds / 60).formatted(.number.locale(locale).grouping(.never))
            overtime = input.text(details.overtimeSeconds.scaledIfRepresentable(times: 1, over: 3600))
            quantity = input.text(details.pieces.isPositive ? details.pieces : details.fixedPeriods)
        }
    }

    private func pay(_ day: FinancialDate, existing: NativeJobTerms?) throws -> NativeJobTerms {
        let percent = try input.number(deduction)
        let multiplier = basis == 0 ? try input.number(overtime, empty: .one) : .one
        guard let amount = try input.money(rate, edit.job.currency), amount.isPositive,
            let fraction = percent.scaledIfRepresentable(times: 1, over: 100),
            let adjustments = PayAdjustments.ifValid(overtimeMultiplier: multiplier, userDeductionRate: fraction)
        else { throw DomainValidationError.invalidValue("pay") }
        let method: PayBasis
        switch basis {
        case 1: method = .fixed(amount)
        case 2:
            guard let label = DomainText.label(unit, maximumLength: 80) else {
                throw DomainValidationError.invalidValue("unit")
            }
            method = .piece(amount, unitName: label)
        default: method = .hourly(amount)
        }
        let reference = basis == 0 || hours.isEmpty ? nil : try input.number(hours)
        guard let definition = PayDefinition.ifValid(basis: method, adjustments: adjustments),
            reference?.isPositive ?? true
        else { throw DomainValidationError.invalidValue("pay basis") }
        return .init(id: existing?.id ?? .init(), starts: day, definition: definition, referenceHours: reference)
    }

    private func details(_ day: FinancialDate) throws -> NativeShiftDetails {
        let minutes = try input.number(unpaid)
        var details = NativeShiftDetails(
            day: day, startedAt: start, endedAt: end,
            unpaidBreakSeconds: NativeShiftDetails.seconds(minutes: minutes))
        switch edit.job.terms(on: day)?.definition.basis {
        case .hourly:
            guard let seconds = try input.number(overtime).scaledIfRepresentable(times: 3600, over: 1)
            else { throw DomainValidationError.invalidValue("overtime") }
            details.overtimeSeconds = seconds
        case .fixed: details.fixedPeriods = try input.number(quantity)
        case .piece: details.pieces = try input.number(quantity)
        case nil: break
        }
        return details
    }

    private func save() async {
        guard let day = MacFinancialDateText.localDay(start) else { return }
        saving = true
        defer { saving = false }
        problem = nil
        let accepted = await ledger.updateLife(edit.life) { book in
            switch edit.entry {
            case .pay(let existing):
                try book.saveTerms(pay(day, existing: existing), jobID: edit.job.id)
            case .shift(let existing):
                let value = try details(day)
                if let issue = NativeWorkRecords.problem(value, in: edit.job, replacing: existing?.id) {
                    problem = message(issue)
                    throw DomainValidationError.invalidValue("shift")
                }
                if let existing {
                    try book.correctShift(existing.id, details: value, jobID: edit.job.id, at: Date())
                } else {
                    try book.recordShift(value, jobID: edit.job.id)
                }
            }
        }
        if accepted { dismiss() } else if problem == nil { problem = "Check the shift and pay terms." }
    }

    private func message(_ issue: NativeShiftProblem) -> LocalizedStringKey {
        switch issue {
        case .span: "The end must be after the start."
        case .unpaidBreak: "The unpaid break is longer than the shift."
        case .noTerms: "No pay terms apply on this day."
        case .quantities: "Enter the quantity this pay basis uses."
        case .overtime: "Overtime is longer than the paid time."
        case .overlap: "This shift overlaps another shift of this job."
        }
    }
}
