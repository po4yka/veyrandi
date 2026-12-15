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
    @State private var payment = MacPaymentTerms()
    @State private var review: LedgerCommand?
    @State private var preview: [NativeSchedulePoint] = []
    @State private var failed = false
    @State private var loaded = false
    @FocusState private var focus: Bool

    private var isPayment: Bool { kind == .payment || kind == .series }

    private var units: [AccountUnit] {
        let accounts = read.ledger.accounts.filter { $0.metadata.state.isActive }.map(\.id)
        return read.ledger.units.filter { $0.metadata.state.isActive && accounts.contains($0.account.id) }
    }

    private var money: Money? {
        let code = isPayment ? units.first { $0.id == unit }?.currency : Currency(isoCode: currency)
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
                    if isPayment {
                        paymentFields
                    } else {
                        Picker("Currency", selection: $currency) {
                            ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
                        }.disabled(original != nil)
                            .onChange(of: currency) {
                                if original == nil { goalTerms.linked = nil }
                            }
                        MacGoalFields(
                            book: read.ledger, currency: Currency(isoCode: currency), terms: $goalTerms, end: $end)
                    }
                } header: {
                    Text(kind.title).font(.body.weight(.medium))
                }
                .disabled(review != nil)
                if review != nil {
                    ForEach(preview) { item in
                        LabeledContent {
                            LumenMoneyText(
                                money: item.amount, size: .row, signed: payment.isIncome, estimated: item.estimated)
                        } label: {
                            MacFinancialDateText(day: item.day)
                        }
                    }
                }
                if failed { Text("Check the fields and try again.") }
                if ledger.read?.basis != read.basis { Text("The book changed. Check the latest version.") }
            }
        }
        .formStyle(.grouped).scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom) { footer.padding() }
        .onAppear {
            if !loaded { load(); loaded = true }; focus = true
        }
    }

    @ViewBuilder private var footer: some View {
        if let review, !hidden {
            MacPlanConfirmation(
                ledger: ledger, read: read, command: review, back: { self.review = nil }, finish: { finish(true) })
        } else {
            HStack {
                Button("Cancel") { finish(false) }.keyboardShortcut(.cancelAction)
                Spacer()
                Button(isPayment && payment.frequency != .once ? "Review changes" : "Save") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(
                        hidden || !ledger.canSave || money?.isPositive != true || name.isEmpty
                            || ledger.read?.basis != read.basis
                    )
                    .accessibilityIdentifier("savePlan")
            }
        }
    }

    private var paymentFields: some View {
        Group {
            Picker(
                "Type",
                selection: Binding(
                    get: { payment.direction },
                    set: {
                        guard original == nil, payment.direction != $0 else { return }
                        payment.direction = $0
                        payment.category = nil
                    })
            ) {
                Text("Expense").tag(ObligationDirection.payable)
                Text("Income").tag(ObligationDirection.receivable)
            }
            .pickerStyle(.segmented).disabled(original != nil).accessibilityIdentifier("planDirection")
            Picker("Account", selection: $unit) {
                ForEach(units, id: \.id) { item in
                    let label = read.ledger.accounts.first { $0.id == item.account.id }?.name ?? ""
                    Text(verbatim: label + " · " + item.currency.code).tag(Optional(item.id))
                }
            }
            DatePicker("Date", selection: $start, displayedComponents: .date)
            MacPaymentFields(terms: $payment, book: read.ledger, start: start, editing: kind == .series)
        }
    }

    private func load() {
        currency = ledger.currencies?.reportingCurrency?.code ?? units.first?.currency.code ?? currency
        unit = units.first?.id
        if let day = MacFinancialDateText.localDay(Date()),
            let range = NativeStoryMonth(containing: day).periodIfAvailable
        {
            end = display(range.end)
        }
        if kind == .series { payment.frequency = .monthly }
        guard let original else { return }
        name = original.name
        let initial: Money?
        switch original.item {
        case .series(let row):
            guard let input = NativeOccurrenceCommands.editInputIfAvailable(row.id, in: read.ledger) else {
                failed = true; return
            }
            payment.load(input)
            unit = input.account.id
            initial = input.amount
            let day = MacFinancialDateText.localDay(Date()) ?? input.start
            start = display(max(day, input.start))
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

}

extension MacPlanForm {
    private func save() {
        guard let money, let first = MacFinancialDateText.localDay(start),
            let last = MacFinancialDateText.localDay(end)
        else { failed = true; return }
        if isPayment, payment.frequency != .once {
            guard let session = ledger.session, session.financialRead?.basis == read.basis else {
                failed = true; return
            }
            do {
                let input = try paymentInput(money, first: first)
                let now = Date()
                preview = try NativeOccurrenceCommands.previewSchedule(
                    input, editing: original != nil, in: read.ledger,
                    today: MacFinancialDateText.localDay(now) ?? first, at: now)
                review = try prepare(money, first: first, last: last, device: session.deviceID, now: now)
                failed = false
            } catch { failed = true }
            return
        }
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
        case .payment, .series:
            let input = try paymentInput(money, first: first)
            let stamp = NativeOccurrenceStamp(operationID: UUID(), deviceID: device, instant: now)
            if original != nil {
                return try NativeOccurrenceCommands.saveThisAndLater(input, read: read, stamp: stamp).command
            }
            return try NativeOccurrenceCommands.save(input, read: read, stamp: stamp).command
        case .budget, .subscription: throw DomainValidationError.conflict
        }
    }

    private func paymentInput(_ money: Money, first: FinancialDate) throws -> NativeRepeatingPaymentInput {
        guard let unit else { throw DomainValidationError.conflict }
        let space = read.ledger.spaceID
        var input = NativeRepeatingPaymentInput(
            spaceID: space, name: name, amount: money, isEstimate: payment.estimate,
            account: .init(spaceID: space, id: unit),
            category: payment.category.map { .init(spaceID: space, id: $0) },
            note: payment.note.isEmpty ? nil : payment.note,
            schedule: payment.schedule(first), missingDay: payment.missing, start: first,
            timeZoneIdentifier: payment.zone)
        if case .series(let row) = original?.item { input.id = row.id }
        input.direction = payment.direction
        input.repeats = payment.frequency != .once
        return input
    }
}
