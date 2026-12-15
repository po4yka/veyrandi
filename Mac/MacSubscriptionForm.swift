import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacSubscriptionForm: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let original: MacPlanRow?
    let finish: (Bool) -> Void
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    @State private var input: NativeSubscriptionFields?
    @State private var review: NativeSubscriptionPrepared?
    @State private var failed = false
    @State private var start = Date()

    var body: some View {
        Form {
            if hidden {
                Text("Show amounts to edit this record.")
            } else if let review {
                summary(review)
            } else if let fields = Binding($input) {
                editor(fields)
            }
            if failed { Text("Could not save. Check the book and try again.") }
            HStack {
                Button("Cancel") { finish(false) }.keyboardShortcut(.cancelAction)
                Spacer()
                if let review {
                    Button("Save subscription") { submit(review) }
                        .disabled(hidden || !ledger.canSave || read.basis != ledger.read?.basis)
                } else {
                    Button("Review changes") { prepare() }
                        .disabled(hidden || !ledger.canSave || input?.inputIssue(locale: locale) != nil)
                }
            }
        }.formStyle(.grouped).scrollContentBackground(.hidden)
            .onAppear { if input == nil { load() } }
    }

    private func load() {
        guard let today = MacFinancialDateText.localDay(Date()) else { failed = true; return }
        let plan: SubscriptionPlan?
        if case .subscription(let item) = original?.item { plan = item } else { plan = nil }
        var fields = NativeSubscriptionFields(original: plan, spaceID: read.ledger.spaceID, day: today, locale: locale)
        if plan == nil { fields.currency = ledger.currencies?.reportingCurrency ?? read.ledger.units.first?.currency }
        input = fields
    }

    @ViewBuilder private func editor(_ fields: Binding<NativeSubscriptionFields>) -> some View {
        Section("Subscriptions") {
            TextField("Name", text: fields.name)
            Picker("Currency", selection: fields.currency) {
                ForEach(Currency.supportedCodes, id: \.self) { code in
                    Text(verbatim: code).tag(Currency(isoCode: code))
                }
            }
            Toggle("Unknown price", isOn: fields.unknownCharge)
            if !fields.wrappedValue.unknownCharge {
                TextField("Price", text: fields.amount)
                Toggle("Variable price", isOn: fields.priceVaries)
                if fields.wrappedValue.priceVaries {
                    TextField("Minimum", text: fields.lowest)
                    TextField("Maximum", text: fields.highest)
                }
            }
            Picker("Repeat", selection: fields.cycle) {
                ForEach(SubscriptionCycle.allCases, id: \.self) { Text(LocalizedStringKey($0.rawValue)).tag($0) }
            }
            Stepper(value: fields.interval, in: 1...365) {
                LabeledContent("Interval", value: fields.wrappedValue.interval.formatted())
            }
            if original == nil {
                DatePicker("Start date", selection: $start, displayedComponents: .date)
                    .onChange(of: start, initial: true) { _, date in
                        guard let day = MacFinancialDateText.localDay(date) else { return }
                        fields.wrappedValue.start = day
                        fields.wrappedValue.anchor = day
                        fields.wrappedValue.weekdays = [NativeStoryMonth.weekday(of: day)]
                        fields.wrappedValue.scheduleDay = day.day
                        fields.wrappedValue.scheduleMonth = day.month
                        fields.wrappedValue.horizonEnd = day.addingDaysIfInRange(364) ?? day
                    }
            } else {
                Text("From the next charge")
            }
        }
    }

    @ViewBuilder private func summary(_ value: NativeSubscriptionPrepared) -> some View {
        Text(verbatim: value.plan.subscription.name).font(.body.weight(.medium))
        if let costs = value.calculation.value {
            LabeledContent("Scheduled charges") {
                LumenMoneyText(money: costs.scheduled.target?.quantizedMoney?.money, size: .row)
            }
            LabeledContent("Normalized monthly cost") {
                LumenMoneyText(money: costs.normalizedMonthly.target?.quantizedMoney?.money, size: .row)
            }
        }
        ForEach(input?.schedulePreview(locale: locale, at: Date()) ?? []) { point in
            LabeledContent {
                LumenMoneyText(money: point.amount, size: .row, estimated: point.estimated)
            } label: {
                MacFinancialDateText(day: point.day)
            }
        }
        if !value.calculation.gaps.isEmpty { Text("Some values are unavailable.") }
        Button("Change review") {
            review = nil; failed = false
        }
    }

    private func prepare() {
        guard let input, let session = ledger.session, session.financialRead?.basis == read.basis,
            let today = MacFinancialDateText.localDay(Date())
        else { failed = true; return }
        let instant = Date()
        do {
            let plan = try input.plan(locale: locale, at: instant)
            review = try NativeSubscriptionPreparation.prepare(
                .init(
                    proposed: plan, original: input.original, operationID: UUID(), cutoff: today,
                    timeZoneIdentifier: TimeZone.current.identifier),
                read: read, deviceID: session.deviceID, at: instant)
            failed = false
        } catch { failed = true }
    }

    private func submit(_ review: NativeSubscriptionPrepared) {
        Task {
            failed = !(await ledger.apply(in: read) { _, _ in review.command })
            if !failed { finish(true) }
        }
    }
}
