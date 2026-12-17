import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacBudgetRule {
    var category: EntityID<VeyrandiCore.Category>?
    var name = ""
    var value = NativeCashBudgetRule()
    var due = Date()

    mutating func load(_ input: NativeCashBudgetInput, locale: Locale) {
        if case .existing(let item) = input.category { category = item.id }
        value = input.rule
        value.targetText = value.target.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
        value.contributionText = value.contribution.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
        value.minimumText = value.minimumReserve.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
        due = value.dueDate?.macDate ?? due
    }

    private struct Field {
        let text: String
        let label: Text
        var required = false
        var allowsZero = false
    }

    func issue(currency: Currency, locale: Locale) -> Text? {
        if category == nil, let issue = MacFormIssue.name(name) { return issue }
        let needsTarget = value.kind == .refill || value.kind == .byDate
        let needsContribution = value.kind == .fixed || value.kind == .recurring
        var fields: [Field] = [Field(text: value.targetText, label: Text("Target"), required: needsTarget)]
        if needsContribution {
            fields.append(Field(text: value.contributionText, label: Text("Contribution"), required: true))
        }
        fields.append(Field(text: value.minimumText, label: Text("Minimum reserve"), allowsZero: true))
        for field in fields where field.required || !field.text.isEmpty {
            let (text, label, allowsZero) = (field.text, field.label, field.allowsZero)
            if let issue = MacFormIssue.amount(
                text, in: label, currency: currency, locale: locale, allowsZero: allowsZero)
            {
                return issue
            }
        }
        return nil
    }

    func apply(to input: inout NativeCashBudgetInput, book: LedgerBook, locale: Locale) throws {
        guard let currency = input.currency else { throw DomainValidationError.conflict }
        if let category {
            guard let item = book.catalog.categories.first(where: { $0.id == category }) else {
                throw DomainValidationError.conflict
            }
            input.category = .existing(item)
        } else {
            input.category = .named(name)
        }
        func parse(_ text: String) throws -> Money? {
            text.isEmpty ? nil : try LocalizedMoneyInput.parse(text, currency: currency, locale: locale)
        }
        input.rule = value
        input.rule.target = try parse(value.targetText)
        input.rule.minimumReserve = try parse(value.minimumText)
        input.rule.dueDate = value.kind == .byDate ? MacFinancialDateText.localDay(due) : nil
        input.rule.contribution =
            value.kind == .fixed || value.kind == .recurring ? try parse(value.contributionText) : nil
    }
}

struct MacCashRuleFields: View {
    let read: FinancialEngineRead
    @Binding var rule: MacBudgetRule

    var body: some View {
        Section("Reserve cash") {
            Picker("Category", selection: $rule.category) {
                Text("New category").tag(EntityID<VeyrandiCore.Category>?.none)
                ForEach(NativeBudgetEnvelopeCategories.available(read: read, excluding: []), id: \.id) { option in
                    Text(verbatim: option.name).tag(Optional(option.id))
                }
            }
            if rule.category == nil {
                TextField("New category", text: $rule.name).accessibilityIdentifier("newCategory")
            }
            Picker("Contribution plan", selection: $rule.value.kind) {
                Text("Manual").tag(NativeCashBudgetRule.Kind.manual)
                Text("Top up").tag(NativeCashBudgetRule.Kind.refill)
                Text("Fixed contribution").tag(NativeCashBudgetRule.Kind.fixed)
                Text("Recurring contribution").tag(NativeCashBudgetRule.Kind.recurring)
                Text("Deadline").tag(NativeCashBudgetRule.Kind.byDate)
            }
            TextField("Target", text: $rule.value.targetText)
            if rule.value.kind == .fixed || rule.value.kind == .recurring {
                TextField("Contribution", text: $rule.value.contributionText)
            }
            if rule.value.kind == .recurring {
                Stepper(value: $rule.value.everyCycles, in: 1...999) {
                    LabeledContent("Periods between contributions", value: rule.value.everyCycles.formatted())
                }
            }
            if rule.value.kind == .byDate {
                DatePicker("Deadline", selection: $rule.due, displayedComponents: .date)
            }
            TextField("Minimum reserve", text: $rule.value.minimumText)
            Stepper(value: $rule.value.priority, in: 0...1000) {
                LabeledContent("Priority", value: rule.value.priority.formatted())
            }
            Toggle("Protect contribution", isOn: $rule.value.protected)
        }
    }
}
