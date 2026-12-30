import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacPurchaseCheck: View {
    let context: MacPurchaseContext
    let showWaits: () -> Void
    let showEarnings: () -> Void
    let setBudget: (() -> Void)?
    @Environment(\.locale) private var locale
    @FocusState private var naming: Bool
    @State private var needsName = false
    @State private var name = ""
    @State private var price = ""
    @State private var currency: Currency?
    @State private var category: EntityID<VeyrandiCore.Category>?
    @State private var repeats: NativeRepeat?
    @State private var result: NativePurchaseCheck?
    @State private var issue: Text?

    private var noBudgets: Bool {
        !context.read.ledger.planning.budgets.contains { $0.budget.metadata.state.isActive }
    }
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
                TextField("Name", text: $name).focused($naming).accessibilityIdentifier("checkName")
                if needsName { Text("Enter a purchase name.").foregroundStyle(.secondary) }
                TextField("Price", text: $price).accessibilityIdentifier("checkPrice")
                MacCapitalCurrency(currency: $currency)
                Picker("Category", selection: $category) {
                    Text("None").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(context.expenseCategories, id: \.id) { item in
                        Text(verbatim: item.name).tag(Optional(item.id))
                    }
                }.accessibilityIdentifier("checkCategory")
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
                    .id(context.read.basis)
                if let issue { issue }
            }.formStyle(.grouped).frame(minWidth: 250)
            resultPanel
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .disabled(busy)
        .onAppear { if currency == nil { currency = context.request.currency } }
        .onChange(of: input) { clear() }
        .onChange(of: name) {
            needsName = false; clear()
        }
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
                    MacPurchaseAnswer(check: result, noBudgets: noBudgets, setBudget: setBudget)
                    MacPurchaseFigures(check: result, showEarnings: showEarnings)
                    MacInstallmentResult(check: result)
                    if case .value = result.parts {
                        Button("Save installment plan") {
                            Task { await wait(result.price, days: 0, installment: true) }
                        }
                    }
                    if case .value(let days) = result.waitDays {
                        LabeledContent("Waiting period in days") { Text(days, format: .number) }
                        Button("Add to waiting list") { Task { await wait(result.price, days: days) } }
                    }
                }.formStyle(.grouped)
            } else {
                ContentUnavailableView(
                    input == nil ? LocalizedStringKey("Enter a price to check the purchase") : "Ready to check",
                    systemImage: "cart")
            }
        }.frame(minWidth: 240, maxWidth: .infinity, maxHeight: .infinity)
    }

    private func clear(keepConfirmation: Bool = false) {
        if !keepConfirmation { planSaved = false }
        plan = nil
        result = nil
        pending = nil
        issue = nil
    }

    private func check() async {
        guard let input else { return }
        busy = true
        defer { busy = false }
        let revision = context.session.book.revision
        let value = await Self.evaluate(input, read: context.read, book: context.session.book, request: context.request)
        guard context.valid, revision == context.session.book.revision, self.input == input else { return }
        result = value
        issue = value == nil ? Text("The purchase check is unavailable.") : nil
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
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            needsName = true
            naming = true
            return
        }
        guard DomainText.label(name, maximumLength: 120) != nil else {
            issue = Text("Enter a name up to 120 characters."); return
        }
        guard context.valid, installment == (plan != nil) || pending == nil else {
            issue = Text("The book changed. Reopen the editor."); return
        }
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
                    fees: String(localized: LocalizedStringResource("Fees", locale: language)),
                    interest: String(localized: LocalizedStringResource("Interest", locale: language)),
                    payment: { String(localized: LocalizedStringResource("Payment \($0) of \($1)", locale: language)) })
                if plan == nil {
                    plan = try NativePurchasePlans.installmentPlan(for: wait, terms: terms, names: names, at: Date())
                }
            }
            pending = wait
            if await context.save(wait, installment: plan) {
                if installment { planSaved = true } else { showWaits() }
            } else {
                issue = Text("The change could not be saved.")
            }
        } catch { issue = MacFormIssue.failure(error) }
    }
}

struct MacPurchaseAnswer: View {
    let check: NativePurchaseCheck
    let noBudgets: Bool
    let setBudget: (() -> Void)?
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden

    private var offersBudget: Bool {
        check.answer == .gap(.noBudget) || (noBudgets && check.answer == .gap(.chooseCategory))
    }

    var body: some View {
        Section {
            sentence.font(Font.allo(.body, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("purchaseAnswer")
            if offersBudget, let setBudget {
                Button("Set a budget", action: setBudget).accessibilityIdentifier("purchaseSetBudget")
            }
        }
    }

    private func money(_ amount: Money, estimated: Bool = false) -> Text {
        let parts = LumenFigureParts.parts(
            amount, currency: amount.currency, hidden: hidden, signed: false, locale: locale)
        return Text(estimated && !hidden ? LumenFigureParts.estimate(parts) : parts)
    }

    @ViewBuilder private var sentence: some View {
        switch check.answer {
        case .fits(let value):
            let left = money(value.after, estimated: value.isEstimated)
            Text("It fits: \(left) left in \(value.envelope.name) after it.")
        case .over(let value):
            Text("Over \(value.envelope.name) by \(money(value.after.negated(), estimated: value.isEstimated)).")
        case .allowance(let value):
            if let short = value.shortBy {
                Text("Short by \(money(short)) until the period ends.")
            } else {
                Text("After it, \(money(value.perDay)) a day is left.")
            }
        case .gap(.chooseCategory) where noBudgets: Text("No budget yet")
        case .gap(.chooseCategory): Text("No category is chosen.")
        case .gap(.noBudget): Text("No budget covers this category.")
        case .gap(.noCurrentPeriod): Text("No budget period covers today.")
        case .gap: Text("The purchase check is unavailable.")
        }
    }
}

struct MacPurchaseFigures: View {
    let check: NativePurchaseCheck
    var showEarnings: (() -> Void)?

    var body: some View {
        Section("Purchase") {
            figure("Price", check.price)
            if case .value(let hours) = check.workHours,
                let rounded = hours.quantizedValueIfRepresentable(using: .hundredths)
            {
                LabeledContent("Hours of work") {
                    Text(rounded.decimalValue, format: .number).accessibilityIdentifier("purchaseHours")
                }
            } else if let showEarnings {
                Button("Set net pay or choose a job in Earnings.", action: showEarnings).buttonStyle(.link)
                    .accessibilityIdentifier("purchaseEarnings")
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
                LabeledContent("Similar purchases in 90 days") { Text(purchases.count, format: .number) }
                if case .value(let amount) = purchases.total { figure("Spent on similar purchases", amount) }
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
