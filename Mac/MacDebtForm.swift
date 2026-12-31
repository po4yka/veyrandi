import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacDebtForm: View {
    let review: MacCapitalReview
    let original: DebtPlan?
    @Environment(\.locale) private var locale
    @State private var draft: NativeDebtInput?
    @State private var principal = ""
    @State private var rate = ""
    @State private var fees = ""
    @State private var minimum = ""
    @State private var priority = String(DebtRepaymentTerms.defaultPriority)
    @State private var paused = false
    @State private var opened = Date()
    @State private var pauseFrom = Date()
    @State private var pauseThrough = Date()
    @State private var interest = false
    @State private var convention = DepositDayCount.actual365
    private var book: LedgerBook { review.edit.source.ledger }

    var body: some View {
        MacCapitalForm(
            review: review, complete: draft != nil, prepare: { if let draft { prepare(draft) } }, fields: { fields })
    }

    @ViewBuilder private var fields: some View {
        Group {
            if let input = Binding($draft) {
                Group {
                    Section {
                        TextField("Name", text: input.name).accessibilityIdentifier("debtName")
                        terms(input)
                    } header: {
                        Text(original == nil ? LocalizedStringKey("New debt") : "Edit debt")
                    }
                    Section("Repayment terms") {
                        TextField("Minimum payment", text: $minimum)
                        TextField("Priority", text: $priority)
                        Toggle("Pause payments", isOn: $paused)
                        if paused {
                            DatePicker("Start date", selection: $pauseFrom, displayedComponents: .date)
                            DatePicker("End date", selection: $pauseThrough, displayedComponents: .date)
                        }
                    }
                }.disabled(review.ready)
                if review.ready {
                    Text("Saving the debt does not move money between accounts.")
                }
            } else if !review.invalid {
                ProgressView().onAppear { load() }
            }
        }
    }

    @ViewBuilder private func terms(_ input: Binding<NativeDebtInput>) -> some View {
        Group {
            Picker("Direction", selection: input.direction) {
                Text("Choose").tag(DebtDirection?.none)
                Text("Money I owe").tag(Optional(DebtDirection.owed))
                Text("Owed to me").tag(Optional(DebtDirection.receivable))
            }.accessibilityIdentifier("debtDirection").onChange(of: input.wrappedValue.direction) { _, next in
                if next != .owed { input.wrappedValue.linkedUnit = nil }
            }
            MacCapitalCurrency(
                currency: Binding(
                    get: { input.wrappedValue.currency },
                    set: { value in
                        guard input.wrappedValue.currency != value else { return }
                        input.wrappedValue.selectCurrency(value)
                        principal = ""; fees = ""; minimum = ""
                    }))
            TextField("Debt amount", text: $principal).accessibilityIdentifier("debtPrincipal")
            DatePicker("Opening date", selection: $opened, displayedComponents: .date)
            if input.wrappedValue.direction == .owed { creditAccount(input) }
            interestFields(input.wrappedValue)
        }.disabled(input.wrappedValue.isSettled)
    }

    private func creditAccount(_ input: Binding<NativeDebtInput>) -> some View {
        let accounts = Set(book.accounts.filter { $0.type == .credit && $0.metadata.state.isActive }.map(\.id))
        let names = MacJournalNames(book)
        let units = book.units.filter {
            ($0.currency == input.wrappedValue.currency && $0.metadata.state.isActive
                && accounts.contains($0.account.id))
                || $0.id == input.wrappedValue.linkedUnit?.id
        }
        return Picker("Linked credit account", selection: input.linkedUnit) {
            Text("None").tag(ScopedReference<AccountUnit>?.none)
            ForEach(units, id: \.id) { unit in
                Text(verbatim: names.accounts[unit.id] ?? unit.currency.code)
                    .tag(Optional(ScopedReference(spaceID: book.spaceID, id: unit.id)))
            }
        }
    }

    @ViewBuilder private func interestFields(_ input: NativeDebtInput) -> some View {
        Toggle("Interest-bearing", isOn: $interest).disabled(input.hasRateHistory)
        if interest {
            if !input.hasRateHistory { TextField("Annual rate (%)", text: $rate) }
            TextField("Opening fees", text: $fees)
            Picker("Day count", selection: $convention) {
                Text(verbatim: "ACT/365").tag(DepositDayCount.actual365)
                Text(verbatim: "ACT/360").tag(DepositDayCount.actual360)
                Text(verbatim: "30E/360").tag(DepositDayCount.thirtyE360)
            }
        }
    }

    private func load() {
        do {
            if let original {
                let input = try NativeDebtInput(editing: original)
                draft = input
                opened = original.opened.macDate ?? opened
                principal = LocalizedMoneyInput.text(original.debt.definition.principal, locale: locale)
                interest = original.policy.accrual == .datedTerms
                convention = original.policy.dayCount
                rate =
                    input.annualRate.map { NativeDebtRateInput.percentText($0, localeIdentifier: locale.identifier) }
                    ?? ""
                fees = original.policy.initialFees.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
                minimum = input.repayment.minimum.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
                priority = String(input.repayment.priority)
                if let pause = input.repayment.pause {
                    paused = true
                    pauseFrom = pause.start.macDate ?? pauseFrom
                    pauseThrough = pause.end.macDate ?? pauseThrough
                }
            } else {
                var input = NativeDebtInput(spaceID: book.spaceID, opened: review.edit.today)
                input.currency = review.ledger.currencies?.reportingCurrency ?? book.units.first?.currency
                draft = input
            }
        } catch { review.invalid = true }
    }

    private func issue(_ entered: NativeDebtInput) -> Text? {
        if let name = MacFormIssue.name(entered.name) { return name }
        if !entered.isSettled && entered.direction == nil { return Text("Choose a direction in Direction.") }
        guard let currency = entered.currency else { return Text("Choose a currency in Currency.") }
        if let amount = MacFormIssue.amount(principal, in: Text("Debt amount"), currency: currency, locale: locale) {
            return amount
        }
        if let terms = termsIssue(entered, currency: currency) { return terms }
        if Int(priority.trimmingCharacters(in: .whitespaces)) == nil {
            return Text("Enter a whole number in Priority.")
        }
        if paused, let start = MacFinancialDateText.localDay(pauseFrom),
            let end = MacFinancialDateText.localDay(pauseThrough)
        {
            return MacFormIssue.dates(start: start, end: end)
        }
        return nil
    }

    private func prepare(_ entered: NativeDebtInput) {
        if let found = issue(entered) {
            review.issue = found
            review.invalid = true
            return
        }
        review.prepare { device, now in
            guard let currency = entered.currency, let day = MacFinancialDateText.localDay(opened),
                let order = Int(priority.trimmingCharacters(in: .whitespaces))
            else { throw DomainValidationError.invalidValue("debt terms") }
            var input = entered.continued(among: book.capital.debts)
            input.opened = day
            if !input.isSettled {
                if !input.hasRateHistory {
                    input.annualRate =
                        interest ? try NativeDebtRateInput.parse(rate, localeIdentifier: locale.identifier) : nil
                }
                input.policy = .init(
                    dayCount: convention, accrual: interest ? .datedTerms : .interestFree,
                    initialFees: interest && !fees.isEmpty
                        ? try LocalizedMoneyInput.parse(fees, currency: currency, locale: locale) : nil)
            }
            input.repayment = try .init(
                minimum: minimum.isEmpty ? nil : LocalizedMoneyInput.parse(minimum, currency: currency, locale: locale),
                priority: order, pause: pauseRange())
            let amount = try LocalizedMoneyInput.parse(principal, currency: currency, locale: locale)
            return try NativeDebtPreparation.prepare(
                input, principal: amount, read: review.edit.source,
                deviceID: device, at: now
            ).command
        }
    }

    private func pauseRange() throws -> FinancialDateRange? {
        guard paused else { return nil }
        guard let start = MacFinancialDateText.localDay(pauseFrom),
            let end = MacFinancialDateText.localDay(pauseThrough)
        else { throw DomainValidationError.invalidValue("pause") }
        return try .init(start: start, end: end)
    }
}

extension MacDebtForm {
    private func termsIssue(_ entered: NativeDebtInput, currency: Currency) -> Text? {
        if interest && !entered.isSettled && !entered.hasRateHistory {
            do {
                _ = try NativeDebtRateInput.parse(rate, localeIdentifier: locale.identifier)
            } catch DomainValidationError.outOfRange {
                return Text("Enter a rate of zero or more in Annual rate (%).")
            } catch {
                return Text("Enter a number in Annual rate (%).")
            }
        }
        var optional: [(String, LocalizedStringKey)] = [(minimum, "Minimum payment")]
        if interest { optional.insert((fees, "Opening fees"), at: 0) }
        for (text, field) in optional where !text.isEmpty {
            let found = MacFormIssue.amount(
                text, in: Text(field), currency: currency, locale: locale, allowsZero: true)
            if let found { return found }
        }
        return nil
    }
}
