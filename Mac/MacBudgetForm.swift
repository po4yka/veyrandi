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
    @Bindable var draft: MacPlanDraft
    @State private var issue: Text?
    @State private var saving = false
    @FocusState private var naming: Bool

    struct Fields {
        var name = ""
        var currency = Currency.eur
        var start = Date()
        var end = Date()
        var frequency = Frequency.months
        var interval = 1
        var cash = false
        var limits = MacBudgetLimits()
        var reservation = MacBudgetRule()
        var loaded = false
        var unsupported = false
    }

    enum Frequency { case single, days, weeks, months, years }

    private var plan: BudgetPlan? {
        if case .budget(let plan, _) = original?.item { return plan }
        return nil
    }
    private var source: NativeCashBudgetSource? {
        NativeCashBudgetFunding.sources(in: read.ledger).first { $0.plan.budget.id == plan?.budget.id }
    }

    var body: some View {
        form
            .macFormBar { actions }
            .onAppear {
                if !draft.budget.loaded { load(); draft.budget.loaded = true }
                naming = true
            }
    }

    private var form: some View {
        Form {
            if hidden {
                Text("Show amounts to edit this record.")
            } else if draft.budget.unsupported {
                Text("This budget is unavailable.")
            } else {
                Group {
                    Section("Budgets") {
                        TextField("Name", text: $draft.budget.name).focused($naming).accessibilityIdentifier("planName")
                        Picker("Budget type", selection: $draft.budget.cash) {
                            Text("Spending limit").tag(false)
                            Text("Set aside money").tag(true)
                        }.disabled(plan != nil).accessibilityIdentifier("budgetType")
                        Picker("Currency", selection: $draft.budget.currency) {
                            ForEach(Currency.supportedCodes.compactMap { Currency(isoCode: $0) }, id: \.self) {
                                Text(verbatim: $0.code).tag($0)
                            }
                        }.disabled(plan != nil)
                    }
                    dates
                    if draft.budget.cash {
                        MacCashRuleFields(read: read, rule: $draft.budget.reservation)
                    } else {
                        MacLimitFields(read: read, currency: draft.budget.currency, limits: $draft.budget.limits)
                    }
                }.disabled(saving)
                if read.basis != ledger.read?.basis { Text("The book changed. Reopen the editor.") }
            }
        }
        .formStyle(.grouped).scrollContentBackground(.hidden)
    }

    private var actions: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let issue, !hidden { issue.accessibilityIdentifier("budgetIssue") }
            buttons
        }
    }

    private var buttons: some View {
        HStack {
            Button("Cancel") { finish(false) }.keyboardShortcut(.cancelAction).disabled(saving)
            Spacer()
            Button("Save") { Task { await save() } }.keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent).accessibilityIdentifier("budgetSave")
                .disabled(
                    hidden || saving || draft.budget.unsupported || draft.budget.name.isEmpty || !ledger.canSave
                        || ledger.read?.basis != read.basis)
        }
    }

    private func save() async {
        guard let command = prepare() else { return }
        saving = true
        defer { saving = false }
        let saved = await ledger.apply(in: read) { _, _ in command }
        if saved {
            finish(true)
        } else {
            issue = Text("Could not save. Check the book and try again.")
        }
    }

    private var dates: some View {
        Section("Schedule") {
            DatePicker("Start date", selection: $draft.budget.start, displayedComponents: .date)
            DatePicker("End date", selection: $draft.budget.end, displayedComponents: .date)
            Picker("Repeat", selection: $draft.budget.frequency) {
                Text("Once").tag(Frequency.single)
                Text("Days").tag(Frequency.days)
                Text("Weeks").tag(Frequency.weeks)
                Text("Months").tag(Frequency.months)
                Text("Years").tag(Frequency.years)
            }
            if draft.budget.frequency != .single {
                Stepper(value: $draft.budget.interval, in: 1...1000) {
                    LabeledContent("Repeat every", value: draft.budget.interval.formatted(.number.locale(locale)))
                }
            }
        }
    }
}

extension MacBudgetForm {
    fileprivate func cycle(_ first: FinancialDate, _ last: FinancialDate) -> BudgetCycle {
        switch draft.budget.frequency {
        case .single: .days(max(1, first.days(to: last) + 1))
        case .days: .days(draft.budget.interval)
        case .weeks: .weeks(draft.budget.interval)
        case .months: .months(draft.budget.interval)
        case .years: .years(draft.budget.interval)
        }
    }

    fileprivate func load() {
        guard let plan else {
            draft.budget.currency =
                ledger.currencies?.reportingCurrency ?? read.ledger.units.first?.currency ?? draft.budget.currency
            if let day = MacFinancialDateText.localDay(Date()),
                let range = NativeStoryMonth(containing: day).periodIfAvailable
            {
                draft.budget.start = range.start.macDate ?? draft.budget.start
                draft.budget.end = range.end.macDate ?? draft.budget.end
            }
            return
        }
        draft.budget.name = plan.budget.definition.name
        draft.budget.currency = plan.budget.definition.currency
        draft.budget.start = plan.schedule.anchor.macDate ?? draft.budget.start
        draft.budget.end = plan.schedule.horizon.end.macDate ?? draft.budget.end
        switch plan.schedule.cycle {
        case .days(let value):
            draft.budget.frequency =
                value == plan.schedule.anchor.days(to: plan.schedule.horizon.end) + 1 ? .single : .days
            draft.budget.interval = value
        case .weeks(let value): draft.budget.frequency = .weeks; draft.budget.interval = value
        case .months(let value): draft.budget.frequency = .months; draft.budget.interval = value
        case .years(let value): draft.budget.frequency = .years; draft.budget.interval = value
        }
        draft.budget.cash = plan.budget.definition.mode == .cashAssignment
        if draft.budget.cash {
            guard let source, let input = NativeCashBudgetInput.editingIfAvailable(source) else {
                draft.budget.unsupported = true; return
            }
            draft.budget.reservation.load(input, locale: locale)
        } else {
            guard let input = NativeBudgetInput.editingIfAvailable(plan) else {
                draft.budget.unsupported = true; return
            }
            draft.budget.limits.load(input, locale: locale)
        }
    }

    fileprivate func prepare() -> LedgerCommand? {
        guard let session = ledger.session, session.financialRead?.basis == read.basis else {
            issue = Text("The book changed. Reopen the editor."); return nil
        }
        guard let first = MacFinancialDateText.localDay(draft.budget.start),
            let last = MacFinancialDateText.localDay(draft.budget.end)
        else {
            issue = Text("Choose a start date and an end date."); return nil
        }
        let currency = draft.budget.currency
        if let found = MacFormIssue.name(draft.budget.name) ?? MacFormIssue.dates(start: first, end: last)
            ?? (draft.budget.cash
                ? draft.budget.reservation.issue(currency: currency, locale: locale)
                : draft.budget.limits.issue(currency: currency, locale: locale, book: read.ledger))
        {
            issue = found; return nil
        }
        issue = nil
        do {
            if draft.budget.cash {
                var input = NativeCashBudgetInput(spaceID: read.ledger.spaceID, anchor: first, horizonEnd: last)
                if let source { input = try NativeCashBudgetInput(editing: source) }
                input.name = draft.budget.name
                input.currency = draft.budget.currency
                input.anchor = first
                input.horizonEnd = last
                input.cycle = cycle(first, last)
                try draft.budget.reservation.apply(to: &input, book: read.ledger, locale: locale)
                return try NativeCashBudgetPreparation.prepare(
                    input, read: read, deviceID: session.deviceID, at: Date()
                ).command
            } else {
                var input = NativeBudgetInput(spaceID: read.ledger.spaceID, anchor: first, horizonEnd: last)
                if let plan { input = try NativeBudgetInput(editing: plan) }
                input.name = draft.budget.name
                input.currency = draft.budget.currency
                input.anchor = first
                input.horizonEnd = last
                input.cycle = cycle(first, last)
                let amounts = try draft.budget.limits.apply(to: &input, locale: locale)
                return try NativeBudgetPreparation.prepare(
                    input, amounts: amounts, read: read, deviceID: session.deviceID, at: Date()
                ).command
            }
        } catch {
            issue = MacFormIssue.failure(error)
            return nil
        }
    }
}
