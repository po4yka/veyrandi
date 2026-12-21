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
    @Binding var input: NativeSubscriptionFields?
    @State private var review: NativeSubscriptionPrepared?
    @State private var failed = false

    var body: some View {
        VStack(spacing: 0) {
            if hidden {
                Text("Show amounts to edit this record.")
            } else if let review {
                MacInspectorContent {
                    summary(review)
                    issues
                }
            } else {
                Form {
                    if let fields = Binding($input) { editor(fields) }
                    issues
                }.formStyle(.grouped).scrollContentBackground(.hidden)
            }
        }
        .onAppear { if input == nil { load() } }
        .safeAreaInset(edge: .bottom) {
            HStack {
                Button("Cancel") { finish(false) }.keyboardShortcut(.cancelAction)
                Spacer()
                if let review {
                    Button("Save subscription") { submit(review) }.keyboardShortcut(.defaultAction)
                        .disabled(hidden || !ledger.canSave || read.basis != ledger.read?.basis)
                } else {
                    Button("Review changes") { prepare() }.keyboardShortcut(.defaultAction)
                        .disabled(
                            hidden || !ledger.canSave || read.basis != ledger.read?.basis || input == nil
                                || input?.inputIssue(locale: locale) != nil
                                || input?.invalidWebsite == true)
                }
            }.padding()
        }
    }

    @ViewBuilder private var issues: some View {
        if failed { Text("Could not save. Check the book and try again.") }
        if read.basis != ledger.read?.basis { Text("The book changed. Reopen the editor.") }
    }

    private func load() {
        guard let today = MacFinancialDateText.localDay(Date()) else { failed = true; return }
        let plan: SubscriptionPlan?
        if case .subscription(let item) = original?.item { plan = item } else { plan = nil }
        var fields = NativeSubscriptionFields(original: plan, spaceID: read.ledger.spaceID, day: today, locale: locale)
        if plan == nil { fields.currency = ledger.currencies?.reportingCurrency ?? read.ledger.units.first?.currency }
        if let plan, NativeSubscriptionStatus.state(plan, on: today) == .ended {
            fields.startReactivation()
        }
        input = fields
    }

    @ViewBuilder private func editor(_ fields: Binding<NativeSubscriptionFields>) -> some View {
        Section("Subscriptions") {
            TextField("Name", text: fields.name).accessibilityIdentifier("subscriptionName")
            Picker("Currency", selection: fields.currency) {
                ForEach(Currency.supportedCodes, id: \.self) { code in
                    Text(verbatim: code).tag(Currency(isoCode: code))
                }
            }
            .onChange(of: fields.wrappedValue.currency) {
                fields.wrappedValue.amount = ""
                fields.wrappedValue.lowest = ""
                fields.wrappedValue.highest = ""
            }
            Toggle("Unknown price", isOn: fields.unknownCharge)
            if !fields.wrappedValue.unknownCharge {
                TextField("Price", text: fields.amount).accessibilityIdentifier("subscriptionPrice")
                Toggle("Variable price", isOn: fields.priceVaries)
                if fields.wrappedValue.priceVaries {
                    TextField("Minimum", text: fields.lowest)
                    TextField("Maximum", text: fields.highest)
                }
            }
            TextField("Website", text: fields.website).accessibilityIdentifier("subscriptionWebsite")
            if fields.wrappedValue.invalidWebsite {
                Text("Use a secure website address, such as example.com.")
            }
        }
        MacSubscriptionFields(fields: fields, book: read.ledger)
        if let issue = fields.wrappedValue.inputIssue(locale: locale), !fields.wrappedValue.name.isEmpty {
            Text(issue).foregroundStyle(Lumen.secondaryInk)
        }
    }

    @ViewBuilder private func summary(_ value: NativeSubscriptionPrepared) -> some View {
        Text(verbatim: value.plan.subscription.name).font(Font.allo(.body, weight: .medium))
        MacSubscriptionCosts(value: value)
        ForEach(input?.schedulePreview(locale: locale, at: Date()) ?? []) { point in
            LabeledContent {
                LumenMoneyText(money: point.amount, size: .row, estimated: point.estimated)
            } label: {
                MacFinancialDateText(day: point.day)
            }
        }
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
