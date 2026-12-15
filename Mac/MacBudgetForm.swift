import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacBudgetForm: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let original: MacPlanRow?
    let finish: (Bool) -> Void
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    @State private var name = ""
    @State private var currency = Currency.eur
    @State private var start = Date()
    @State private var end = Date()
    @State private var frequency = Frequency.months
    @State private var interval = 1
    @State private var cash = false
    @State private var limits = MacBudgetLimits()
    @State private var reservation = MacBudgetRule()
    @State private var review: LedgerCommand?
    @State private var failed = false
    @State private var loaded = false
    @State private var unsupported = false

    enum Frequency { case single, days, weeks, months, years }

    private var plan: BudgetPlan? {
        if case .budget(let plan, _) = original?.item { return plan }
        return nil
    }
    private var source: NativeCashBudgetSource? {
        NativeCashBudgetFunding.sources(in: read.ledger).first { $0.plan.budget.id == plan?.budget.id }
    }

    var body: some View {
        Form {
            if hidden {
                Text("Show amounts to edit this record.")
            } else if unsupported {
                Text("This budget is unavailable.")
            } else {
                Group {
                    Section("Budgets") {
                        TextField("Name", text: $name).accessibilityIdentifier("planName")
                        Picker("Budget type", selection: $cash) {
                            Text("Spending limit").tag(false)
                            Text("Reserve cash").tag(true)
                        }.disabled(plan != nil)
                        Picker("Currency", selection: $currency) {
                            ForEach(Currency.supportedCodes.compactMap { Currency(isoCode: $0) }, id: \.self) {
                                Text(verbatim: $0.code).tag($0)
                            }
                        }.disabled(plan != nil)
                    }
                    dates
                    if cash {
                        MacCashRuleFields(read: read, rule: $reservation)
                    } else {
                        MacLimitFields(read: read, currency: currency, limits: $limits)
                    }
                }.disabled(review != nil)
                if failed { Text("Check the fields and try again.") }
                if read.basis != ledger.read?.basis { Text("The book changed. Reopen the editor.") }
            }
        }
        .formStyle(.grouped).scrollContentBackground(.hidden)
        .onAppear { if !loaded { load(); loaded = true } }
        .safeAreaInset(edge: .bottom) { actions.padding() }
    }

    @ViewBuilder private var actions: some View {
        if !hidden, let review {
            MacPlanConfirmation(
                ledger: ledger, read: read, command: review,
                back: { self.review = nil }, finish: { finish(true) })
        } else {
            HStack {
                Button("Cancel") { finish(false) }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Review changes") { prepare() }.keyboardShortcut(.defaultAction)
                    .disabled(
                        hidden || unsupported || name.isEmpty || !ledger.canSave || ledger.read?.basis != read.basis)
            }
        }
    }

    private var dates: some View {
        Section("Schedule") {
            DatePicker("Start date", selection: $start, displayedComponents: .date)
            DatePicker("End date", selection: $end, displayedComponents: .date)
            Picker("Repeat", selection: $frequency) {
                Text("Once").tag(Frequency.single)
                Text("Days").tag(Frequency.days)
                Text("Weeks").tag(Frequency.weeks)
                Text("Months").tag(Frequency.months)
                Text("Years").tag(Frequency.years)
            }
            if frequency != .single {
                Stepper(value: $interval, in: 1...1000) { LabeledContent("Interval", value: interval.formatted()) }
            }
        }
    }

    private func cycle(_ first: FinancialDate, _ last: FinancialDate) -> BudgetCycle {
        switch frequency {
        case .single: .days(max(1, first.days(to: last) + 1))
        case .days: .days(interval)
        case .weeks: .weeks(interval)
        case .months: .months(interval)
        case .years: .years(interval)
        }
    }

    private func load() {
        guard let plan else {
            currency = ledger.currencies?.reportingCurrency ?? read.ledger.units.first?.currency ?? currency
            if let day = MacFinancialDateText.localDay(Date()),
                let range = NativeStoryMonth(containing: day).periodIfAvailable
            {
                start = range.start.macDate ?? start
                end = range.end.macDate ?? end
            }
            return
        }
        name = plan.budget.definition.name
        currency = plan.budget.definition.currency
        start = plan.schedule.anchor.macDate ?? start
        end = plan.schedule.horizon.end.macDate ?? end
        switch plan.schedule.cycle {
        case .days(let value):
            frequency = value == plan.schedule.anchor.days(to: plan.schedule.horizon.end) + 1 ? .single : .days
            interval = value
        case .weeks(let value): frequency = .weeks; interval = value
        case .months(let value): frequency = .months; interval = value
        case .years(let value): frequency = .years; interval = value
        }
        cash = plan.budget.definition.mode == .cashAssignment
        if cash {
            guard let source, let input = NativeCashBudgetInput.editingIfAvailable(source) else {
                unsupported = true; return
            }
            reservation.load(input, locale: locale)
        } else {
            guard let input = NativeBudgetInput.editingIfAvailable(plan) else { unsupported = true; return }
            limits.load(input, locale: locale)
        }
    }

    private func prepare() {
        guard let session = ledger.session, session.financialRead?.basis == read.basis,
            let first = MacFinancialDateText.localDay(start), let last = MacFinancialDateText.localDay(end)
        else { failed = true; return }
        do {
            if cash {
                var input = NativeCashBudgetInput(spaceID: read.ledger.spaceID, anchor: first, horizonEnd: last)
                if let source { input = try NativeCashBudgetInput(editing: source) }
                input.name = name
                input.currency = currency
                input.anchor = first
                input.horizonEnd = last
                input.cycle = cycle(first, last)
                try reservation.apply(to: &input, book: read.ledger, locale: locale)
                review = try NativeCashBudgetPreparation.prepare(
                    input, read: read, deviceID: session.deviceID, at: Date()
                ).command
            } else {
                var input = NativeBudgetInput(spaceID: read.ledger.spaceID, anchor: first, horizonEnd: last)
                if let plan { input = try NativeBudgetInput(editing: plan) }
                input.name = name
                input.currency = currency
                input.anchor = first
                input.horizonEnd = last
                input.cycle = cycle(first, last)
                let amounts = try limits.apply(to: &input, locale: locale)
                review = try NativeBudgetPreparation.prepare(
                    input, amounts: amounts, read: read, deviceID: session.deviceID, at: Date()
                ).command
            }
            failed = false
        } catch { failed = true }
    }
}
