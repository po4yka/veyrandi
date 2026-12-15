import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacPurchaseCheck: View {
    let context: MacPurchaseContext
    let showWaits: () -> Void
    @Environment(\.locale) private var locale
    @State private var name = ""
    @State private var price = ""
    @State private var currency: Currency?
    @State private var category: EntityID<VeyrandiCore.Category>?
    @State private var repeats: NativeRepeat?
    @State private var result: NativePurchaseCheck?
    @State private var failed = false
    @State private var busy = false
    @State private var pending: NativePurchaseWait?
    @State private var installments = MacInstallments()
    @State private var note = ""
    @State private var plan: NativePlan?
    @State private var planSaved = false

    private var input: NativePurchaseCheckInput? {
        guard let currency, let money = LocalizedMoneyInput.money(price, currency: currency, locale: locale),
            money.isPositive
        else { return nil }
        let terms = installments.terms(currency: currency, locale: locale)
        if installments.enabled && terms == nil { return nil }
        let payJob = context.session.book.settings.payJob
        return NativePurchaseCheckInput(
            price: money, category: category,
            payees: NativePurchaseEnvelopes.payees(named: name, in: context.read.ledger),
            reportingCurrency: context.request.currency, repeats: repeats, parts: terms,
            payJob: context.ledger.life?.jobs.first(where: { $0.id == payJob }))
    }

    var body: some View {
        HSplitView {
            Form {
                TextField("Name", text: $name).accessibilityIdentifier("checkName")
                TextField("Price", text: $price).accessibilityIdentifier("checkPrice")
                MacCapitalCurrency(currency: $currency)
                Picker("Category", selection: $category) {
                    Text("None").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(context.expenseCategories, id: \.id) { item in
                        Text(verbatim: item.name).tag(Optional(item.id))
                    }
                }
                Picker("Frequency", selection: $repeats) {
                    Text("Once").tag(NativeRepeat?.none)
                    Text("Weekly").tag(Optional(NativeRepeat.weekly))
                    Text("Monthly").tag(Optional(NativeRepeat.monthly))
                    Text("Yearly").tag(Optional(NativeRepeat.yearly))
                }
                MacInstallmentFields(draft: $installments)
                TextField("Note", text: $note)
                if planSaved { Text("Installment plan saved") }
                Button("Check a purchase") { Task { await check() } }
                    .disabled(input == nil).keyboardShortcut(.defaultAction).accessibilityIdentifier("purchaseCheck")
                if failed { Text("Check the fields and the latest changes to this book.") }
            }.formStyle(.grouped).frame(minWidth: 310)
            resultPanel
        }
        .disabled(busy)
        .onAppear { if currency == nil { currency = context.request.currency } }
        .onChange(of: input) { clear() }
        .onChange(of: name) { clear() }
        .onChange(of: note) { clear() }
        .onChange(of: currency) { old, _ in
            if old != nil {
                price = ""
                installments.fees = ""
                installments.interest = ""
            }
        }
        .onChange(of: context.read.basis) { clear() }
        .onChange(of: context.session.book.revision) { clear(keepConfirmation: true) }
    }

    private var resultPanel: some View {
        Group {
            if busy {
                ProgressView()
            } else if let result {
                Form {
                    MacPurchaseFigures(check: result)
                    MacInstallmentResult(check: result)
                    if case .value = result.parts {
                        Button("Save installment plan") {
                            Task { await wait(result.price, days: 0, installment: true) }
                        }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    if case .value(let days) = result.waitDays {
                        LabeledContent("Waiting period in days") { Text(days, format: .number) }
                        Button("Add to waiting list") { Task { await wait(result.price, days: days) } }
                            .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }.formStyle(.grouped)
            } else {
                ContentUnavailableView("Check a purchase", systemImage: "cart")
            }
        }.frame(minWidth: 360)
    }

    private func clear(keepConfirmation: Bool = false) {
        if !keepConfirmation { planSaved = false }
        plan = nil
        result = nil
        pending = nil
        failed = false
    }

    private func check() async {
        guard let input else { return }
        busy = true
        defer { busy = false }
        let revision = context.session.book.revision
        let value = await Self.evaluate(input, read: context.read, book: context.session.book, request: context.request)
        guard context.valid, revision == context.session.book.revision, self.input == input else { return }
        result = value
        failed = value == nil
    }

    @concurrent private static func evaluate(
        _ input: NativePurchaseCheckInput, read: FinancialEngineRead, book: NativePurchaseBook,
        request: MacReport.Request
    ) async -> NativePurchaseCheck? {
        NativePurchaseChecks.evaluateIfAvailable(
            input,
            context: .init(
                read: read, rates: request.preferences.activeRates, book: book, today: request.today, now: Date()))
    }

    private func wait(_ money: Money, days: Int, installment: Bool = false) async {
        guard context.valid, installment == (plan != nil) || pending == nil else { failed = true; return }
        busy = true
        defer { busy = false }
        do {
            var wait =
                try pending
                ?? NativePurchaseWait(
                    name: name, price: money, category: category, startedAt: Date(), tierDays: days,
                    timeZoneIdentifier: context.request.zone.identifier,
                    note: note.trimmingCharacters(in: .whitespacesAndNewlines))
            wait.parts = input?.parts
            if installment, let terms = wait.parts {
                if wait.outcome == nil { try wait.decide(.bought(event: nil), desire: nil, at: Date()) }
                let language = locale
                let names = NativeInstallmentNames(
                    fees: String(localized: "Fees", locale: language),
                    interest: String(localized: "Interest", locale: language),
                    payment: { String(localized: "Payment \($0) of \($1)", locale: language) })
                if plan == nil {
                    plan = try NativePurchasePlans.installmentPlan(for: wait, terms: terms, names: names, at: Date())
                }
            }
            pending = wait
            if await context.save(wait, installment: plan) {
                if installment { planSaved = true } else { showWaits() }
            } else {
                failed = true
            }
        } catch { failed = true }
    }
}

struct MacPurchaseFigures: View {
    let check: NativePurchaseCheck

    var body: some View {
        Section("Purchase") {
            figure("Price", check.price)
            if case .value(let hours) = check.workHours,
                let rounded = hours.quantizedValueIfRepresentable(using: .hundredths)
            {
                LabeledContent("Hours of work") {
                    Text(rounded.decimalValue, format: .number).accessibilityIdentifier("purchaseHours")
                }
            } else {
                Text("Set net pay or choose a job in Earnings.")
            }
            if case .value(let value) = check.savingTime {
                LabeledContent("Months of saving") { Text(value.months.decimalValue, format: .number) }
                figure("Monthly savings", value.perMonth)
            }
            if case .value(let delay) = check.goalDelay {
                LabeledContent(delay.goal) { Text(delay.days, format: .number) }
                figure("Per day", delay.perDay)
            }
            if case .value(let envelope) = check.envelope {
                LabeledContent(envelope.envelope.name) { LumenMoneyText(money: envelope.after, size: .row) }
            }
            if case .value(let allowance) = check.allowance {
                figure("Daily allowance after purchase", allowance.perDay)
                if let amount = allowance.shortBy { figure("Shortfall", amount) }
            }
            if case .value(let purchases) = check.similar {
                LabeledContent("Similar purchases") { Text(purchases.count, format: .number) }
                if case .value(let amount) = purchases.total { figure("Total", amount) }
            }
            if check.missingRate(includingTotal: true) != nil { Text("Some exchange rates are missing.") }
        }
        if !check.repeatedCosts.isEmpty {
            Section("Repeated cost") {
                ForEach(check.repeatedCosts, id: \.years) { item in
                    LabeledContent {
                        LumenMoneyText(money: item.total, size: .row)
                    } label: {
                        HStack {
                            Text("Years"); Text(item.years, format: .number)
                        }
                    }
                }
            }
        }
    }

    private func figure(_ label: LocalizedStringKey, _ value: Money) -> some View {
        LabeledContent(label) { LumenMoneyText(money: value, size: .row) }
    }
}
