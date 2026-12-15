import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacPlanForm: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let kind: MacPlanKind
    let original: MacPlanRow?
    let finish: (Bool) -> Void
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.locale) private var locale
    @State private var name = ""
    @State private var amount = ""
    @State private var currency = Currency.eur.code
    @State private var unit: EntityID<AccountUnit>?
    @State private var start = Date()
    @State private var end = Date()
    @State private var goalTerms = MacGoalTerms()
    @State private var frequency = Frequency.once
    @State private var failed = false
    @State private var loaded = false
    @FocusState private var focus: Bool

    enum Frequency { case once, daily, weekly, monthly, yearly }

    private var units: [AccountUnit] {
        let accounts = read.ledger.accounts.filter { $0.metadata.state.isActive }.map(\.id)
        return read.ledger.units.filter { $0.metadata.state.isActive && accounts.contains($0.account.id) }
    }

    private var money: Money? {
        let code = kind == .payment ? units.first { $0.id == unit }?.currency : Currency(isoCode: currency)
        guard let code else { return nil }
        return LocalizedMoneyInput.money(amount, currency: code, locale: locale)
    }

    var body: some View {
        Form {
            if hidden {
                Text("Show amounts to edit this record.")
            } else {
                Section {
                    TextField("Name", text: $name).focused($focus).accessibilityIdentifier("planName")
                    TextField("Amount", text: $amount).accessibilityIdentifier("planAmount")
                    if kind == .payment {
                        paymentFields
                    } else {
                        Picker("Currency", selection: $currency) {
                            ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
                        }.disabled(original != nil)
                            .onChange(of: currency) {
                                if original == nil { goalTerms.linked = nil }
                            }
                        if kind == .budget {
                            DatePicker("Start date", selection: $start, displayedComponents: .date)
                            DatePicker("End date", selection: $end, displayedComponents: .date)
                        } else {
                            MacGoalFields(
                                book: read.ledger, currency: Currency(isoCode: currency), terms: $goalTerms, end: $end)
                        }
                    }
                } header: {
                    Text(kind.title).font(.body.weight(.medium))
                }
                if failed { Text("Could not save. Check the book and try again.") }
                if ledger.read?.basis != read.basis { Text("The book changed. Check the latest version.") }
            }
            HStack {
                Button("Cancel") { finish(false) }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") { save() }.keyboardShortcut(.defaultAction)
                    .disabled(
                        hidden || !ledger.canSave || money?.isPositive != true || name.isEmpty
                            || ledger.read?.basis != read.basis
                    )
                    .accessibilityIdentifier("savePlan")
            }
        }
        .formStyle(.grouped).scrollContentBackground(.hidden)
        .onAppear {
            if !loaded { load(); loaded = true }; focus = true
        }
    }

    private var paymentFields: some View {
        Group {
            Picker("Account", selection: $unit) {
                ForEach(units, id: \.id) { item in
                    let label = read.ledger.accounts.first { $0.id == item.account.id }?.name ?? ""
                    Text(verbatim: label + " · " + item.currency.code).tag(Optional(item.id))
                }
            }
            DatePicker("Date", selection: $start, displayedComponents: .date)
            Picker("Repeat", selection: $frequency) {
                Text("Once").tag(Frequency.once)
                Text("Daily").tag(Frequency.daily)
                Text("Weekly").tag(Frequency.weekly)
                Text("Monthly").tag(Frequency.monthly)
                Text("Yearly").tag(Frequency.yearly)
            }
        }
    }

    private func load() {
        currency = ledger.currencies?.reportingCurrency?.code ?? units.first?.currency.code ?? currency
        unit = units.first?.id
        if let day = MacFinancialDateText.localDay(Date()),
            let range = NativeStoryMonth(containing: day).periodIfAvailable
        {
            if kind == .budget { start = display(range.start) }
            end = display(range.end)
        }
        guard let original else { return }
        name = original.name
        let initial: Money?
        switch original.item {
        case .budget(let plan, _):
            initial = plan.schedule.limit
            start = display(plan.schedule.anchor)
            end = display(plan.schedule.horizon.end)
        case .goal(let value):
            initial = value.source.target.definition.target
            goalTerms.load(value.source, locale: locale)
            if let day = original.date { end = display(day) }
        default: return
        }
        if let initial {
            currency = initial.currency.code
            amount = LocalizedMoneyInput.text(initial, locale: locale)
        }
    }

    private func display(_ day: FinancialDate) -> Date {
        Calendar(identifier: .gregorian).date(from: .init(year: day.year, month: day.month, day: day.day, hour: 12))
            ?? Date()
    }

    private func save() {
        guard let money, let first = MacFinancialDateText.localDay(start),
            let last = MacFinancialDateText.localDay(end)
        else { failed = true; return }
        Task {
            failed =
                !(await ledger.apply(in: read) { device, now in
                    try prepare(money, first: first, last: last, device: device, now: now)
                })
            if !failed { finish(true) }
        }
    }

    private func prepare(
        _ money: Money, first: FinancialDate, last: FinancialDate, device: UUID, now: Date
    ) throws -> LedgerCommand {
        let space = read.ledger.spaceID
        switch kind {
        case .goal:
            var input = NativeGoalInput(spaceID: space)
            if case .goal(let value) = original?.item { input = try NativeGoalInput(editing: value.source) }
            input.name = name
            input.currency = money.currency
            try goalTerms.apply(to: &input, currency: money.currency, end: last, locale: locale)
            return try NativeGoalPreparation.prepare(
                input, amount: money, read: read, deviceID: device, at: now
            ).command
        case .budget:
            var input = NativeBudgetInput(spaceID: space, anchor: first, horizonEnd: last)
            var amounts = NativeBudgetAmounts(limit: money)
            if case .budget(let plan, _) = original?.item {
                input = try NativeBudgetInput(editing: plan)
                input.anchor = first
                input.horizonEnd = last
                amounts = NativeBudgetAmounts(
                    limit: money, cap: plan.schedule.rollover.cap,
                    envelopes: Dictionary(
                        uniqueKeysWithValues: plan.rules.compactMap { rule in
                            rule.limit.map { (rule.id, $0) }
                        }))
            }
            input.name = name
            input.currency = money.currency
            return try NativeBudgetPreparation.prepare(
                input, amounts: amounts, read: read, deviceID: device, at: now
            ).command
        case .payment:
            guard let unit else { throw DomainValidationError.conflict }
            var input = NativeRepeatingPaymentInput(
                spaceID: space, name: name, amount: money, isEstimate: false, account: .init(spaceID: space, id: unit),
                category: nil, note: nil, schedule: schedule(first), missingDay: .lastValidDay,
                start: first, timeZoneIdentifier: TimeZone.current.identifier)
            input.repeats = frequency != .once
            return try NativeOccurrenceCommands.save(
                input, read: read, stamp: .init(operationID: UUID(), deviceID: device, instant: now)
            ).command
        case .subscription: throw DomainValidationError.conflict
        }
    }

    private func schedule(_ first: FinancialDate) -> RecurrenceSchedule {
        switch frequency {
        case .once, .daily: .daily(every: 1)
        case .weekly: .weekly(every: 1, weekdays: [NativeStoryMonth.weekday(of: first)])
        case .monthly: .monthly(every: 1, day: first.day)
        case .yearly: .yearly(every: 1, month: first.month, day: first.day)
        }
    }
}
