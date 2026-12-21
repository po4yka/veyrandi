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
    @Bindable var draft: MacPlanDraft
    @State private var review: LedgerCommand?
    @State private var preview: [NativeSchedulePoint] = []
    @State private var issue: Text?
    @FocusState private var focus: Bool

    struct Fields {
        var name = ""
        var amount = ""
        var currency = Currency.eur.code
        var unit: EntityID<AccountUnit>?
        var start = Date()
        var end = Date()
        var goalTerms = MacGoalTerms()
        var payment = MacPaymentTerms()
        var loaded = false
    }

    private var isPayment: Bool { kind == .payment || kind == .series }

    private var units: [AccountUnit] {
        let accounts = read.ledger.accounts.filter { $0.metadata.state.isActive }.map(\.id)
        return read.ledger.units.filter { $0.metadata.state.isActive && accounts.contains($0.account.id) }
    }

    private var money: Money? {
        let code =
            isPayment ? units.first { $0.id == draft.plan.unit }?.currency : Currency(isoCode: draft.plan.currency)
        guard let code else { return nil }
        return LocalizedMoneyInput.money(draft.plan.amount, currency: code, locale: locale)
    }

    var body: some View {
        Form {
            if hidden {
                Text("Show amounts to edit this record.")
            } else {
                Section {
                    TextField("Name", text: $draft.plan.name).focused($focus).accessibilityIdentifier("planName")
                    TextField("Amount", text: $draft.plan.amount).accessibilityIdentifier("planAmount")
                    if isPayment {
                        paymentFields
                    } else {
                        Picker("Currency", selection: $draft.plan.currency) {
                            ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
                        }.disabled(original != nil)
                            .onChange(of: draft.plan.currency) {
                                if original == nil { draft.plan.goalTerms.linked = nil }
                            }
                        MacGoalFields(
                            book: read.ledger, currency: Currency(isoCode: draft.plan.currency),
                            terms: $draft.plan.goalTerms,
                            end: $draft.plan.end)
                    }
                } header: {
                    Text(kind.title).font(Font.allo(.body, weight: .medium))
                }
                .disabled(review != nil)
                if review != nil {
                    ForEach(preview) { item in
                        LabeledContent {
                            LumenMoneyText(
                                money: item.amount, size: .row, signed: draft.plan.payment.isIncome,
                                estimated: item.estimated)
                        } label: {
                            MacFinancialDateText(day: item.day)
                        }
                    }
                }
                if let issue { issue }
                if ledger.read?.basis != read.basis { Text("The book changed. Check the latest version.") }
            }
        }
        .formStyle(.grouped).scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom) { footer.padding() }
        .onAppear {
            if !draft.plan.loaded { load(); draft.plan.loaded = true }; focus = true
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
                Button(isPayment && draft.plan.payment.frequency != .once ? "Review changes" : "Save") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(
                        hidden || !ledger.canSave || money?.isPositive != true || draft.plan.name.isEmpty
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
                    get: { draft.plan.payment.direction },
                    set: {
                        guard original == nil, draft.plan.payment.direction != $0 else { return }
                        var payment = draft.plan.payment
                        payment.direction = $0
                        payment.category = nil
                        draft.plan.payment = payment
                    })
            ) {
                Text("Expense").tag(ObligationDirection.payable)
                Text("Income").tag(ObligationDirection.receivable)
            }
            .pickerStyle(.segmented).disabled(original != nil).accessibilityIdentifier("planDirection")
            Picker("Account", selection: $draft.plan.unit) {
                ForEach(units, id: \.id) { item in
                    let label = read.ledger.accounts.first { $0.id == item.account.id }?.name ?? ""
                    Text(verbatim: label + " · " + item.currency.code).tag(Optional(item.id))
                }
            }
            DatePicker("Date", selection: $draft.plan.start, displayedComponents: .date)
            MacPaymentFields(
                terms: $draft.plan.payment, book: read.ledger, start: draft.plan.start, editing: kind == .series)
        }
    }

    private func load() {
        draft.plan.currency =
            ledger.currencies?.reportingCurrency?.code ?? units.first?.currency.code ?? draft.plan.currency
        draft.plan.unit = units.first?.id
        if let day = MacFinancialDateText.localDay(Date()),
            let range = NativeStoryMonth(containing: day).periodIfAvailable
        {
            draft.plan.end = display(range.end)
        }
        if kind == .series { draft.plan.payment.frequency = .monthly }
        guard let original else { return }
        draft.plan.name = original.name
        let initial: Money?
        switch original.item {
        case .series(let row):
            guard let input = NativeOccurrenceCommands.editInputIfAvailable(row.id, in: read.ledger) else {
                issue = Text("This payment series is unavailable."); return
            }
            draft.plan.payment.load(input)
            draft.plan.unit = input.account.id
            initial = input.amount
            let day = MacFinancialDateText.localDay(Date()) ?? input.start
            draft.plan.start = display(max(day, input.start))
        case .goal(let value):
            initial = value.source.target.definition.target
            draft.plan.goalTerms.load(value.source, locale: locale)
            if let day = original.date { draft.plan.end = display(day) }
        default: return
        }
        if let initial {
            draft.plan.currency = initial.currency.code
            draft.plan.amount = LocalizedMoneyInput.text(initial, locale: locale)
        }
    }

    private func display(_ day: FinancialDate) -> Date {
        Calendar(identifier: .gregorian).date(from: .init(year: day.year, month: day.month, day: day.day, hour: 12))
            ?? Date()
    }

}

extension MacPlanForm {
    private var fieldIssue: Text? {
        if let found = MacFormIssue.name(draft.plan.name) { return found }
        let currency: Currency?
        if isPayment {
            guard let unit = units.first(where: { $0.id == draft.plan.unit }) else {
                return Text("Choose an account in Account.")
            }
            currency = unit.currency
        } else {
            currency = Currency(isoCode: draft.plan.currency)
        }
        guard let currency else { return Text("Choose a currency in Currency.") }
        if let found = MacFormIssue.amount(draft.plan.amount, in: Text("Amount"), currency: currency, locale: locale) {
            return found
        }
        return isPayment ? nil : draft.plan.goalTerms.issue(currency: currency, locale: locale)
    }

    private func save() {
        if let fieldIssue { issue = fieldIssue; return }
        guard let money, let first = MacFinancialDateText.localDay(draft.plan.start),
            let last = MacFinancialDateText.localDay(draft.plan.end)
        else { issue = Text("Choose a valid date in Date."); return }
        if isPayment, draft.plan.payment.frequency != .once {
            guard let session = ledger.session, session.financialRead?.basis == read.basis else {
                issue = Text("The book changed. Reopen the editor."); return
            }
            do {
                let input = try paymentInput(money, first: first)
                let now = Date()
                preview = try NativeOccurrenceCommands.previewSchedule(
                    input, editing: original != nil, in: read.ledger,
                    today: MacFinancialDateText.localDay(now) ?? first, at: now)
                review = try prepare(money, first: first, last: last, device: session.deviceID, now: now)
                issue = nil
            } catch { issue = MacFormIssue.failure(error) }
            return
        }
        Task {
            let saved = await ledger.apply(in: read) { device, now in
                try prepare(money, first: first, last: last, device: device, now: now)
            }
            issue = saved ? nil : Text("The change could not be saved.")
            if saved { finish(true) }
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
            input.name = draft.plan.name
            input.currency = money.currency
            try draft.plan.goalTerms.apply(to: &input, currency: money.currency, end: last, locale: locale)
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
        guard let unit = draft.plan.unit else { throw DomainValidationError.conflict }
        let space = read.ledger.spaceID
        var input = NativeRepeatingPaymentInput(
            spaceID: space, name: draft.plan.name, amount: money, isEstimate: draft.plan.payment.estimate,
            account: .init(spaceID: space, id: unit),
            category: draft.plan.payment.category.map { .init(spaceID: space, id: $0) },
            note: draft.plan.payment.note.isEmpty ? nil : draft.plan.payment.note,
            schedule: draft.plan.payment.schedule(first), missingDay: draft.plan.payment.missing, start: first,
            timeZoneIdentifier: draft.plan.payment.zone)
        if case .series(let row) = original?.item { input.id = row.id }
        input.direction = draft.plan.payment.direction
        input.repeats = draft.plan.payment.frequency != .once
        return input
    }
}
