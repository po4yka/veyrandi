import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacLifeInput {
    let locale: Locale

    func text(_ decimal: ExactDecimal?) -> String {
        decimal?.canonicalString.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".") ?? ""
    }

    func number(_ text: String, empty: ExactDecimal = .zero) throws -> ExactDecimal {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return empty }
        guard
            let value = NativeLocalizedDecimalInput.value(
                trimmed, maximumFractionDigits: 6, localeIdentifier: locale.identifier), !value.isNegative
        else { throw DomainValidationError.invalidValue("quantity") }
        return value
    }

    func money(_ text: String, _ currency: Currency) throws -> Money? {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return nil }
        return try LocalizedMoneyInput.parse(text, currency: currency, locale: locale)
    }
}

struct MacLifeEditor: View {
    let ledger: MacLedger
    let edit: MacLifeEdit
    let request: MacReport.Request
    let saved: (UUID) -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var currency: Currency?
    @State private var quantity = "1"
    @State private var amount = ""
    @State private var note = ""
    @State private var dated = true
    @State private var starts = Date()
    @State private var ends = Date()
    @State private var limited = false
    @State private var frequency = 0
    @State private var weekdays: Set<Int> = [1]
    @State private var monthDay = 1
    @State private var saving = false
    @State private var issue: Text?
    @State private var loaded = false
    private var input: MacLifeInput { .init(locale: locale) }

    var body: some View {
        VStack {
            Form {
                Section {
                    TextField("Name", text: $name).accessibilityIdentifier("lifeName")
                    if edit.kind != .items {
                        MacCapitalCurrency(currency: $currency)
                            .disabled(edit.row != nil && edit.kind != .weekends)
                    }
                }
                switch edit.kind {
                case .shopping: TextField("Note", text: $note)
                case .jobs: EmptyView()
                case .items:
                    TextField("Quantity", text: $quantity)
                    Toggle("Purchase date", isOn: $dated)
                    if dated { DatePicker("Date", selection: $starts, displayedComponents: .date) }
                    if edit.row != nil { Toggle("I no longer have it", isOn: $limited) }
                    if limited {
                        DatePicker("Last day", selection: $ends, in: ...Date(), displayedComponents: .date)
                    }
                case .weekends:
                    TextField("Budget", text: $amount)
                    dates
                case .habits:
                    TextField("Usual cost", text: $amount)
                    schedule
                    dates
                }
            }.formStyle(.grouped)
            if let issue { issue }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") { Task { await save() } }.keyboardShortcut(.defaultAction)
                    .disabled(!ledger.canSave || currency == nil || DomainText.label(name, maximumLength: 80) == nil)
                    .accessibilityIdentifier("lifeSave")
            }.padding()
        }.frame(width: 450, height: 460).disabled(saving).interactiveDismissDisabled(saving)
            .onAppear { if !loaded { load(); loaded = true } }
    }

    @ViewBuilder private var dates: some View {
        DatePicker("Starts", selection: $starts, displayedComponents: .date)
        if edit.kind == .habits { Toggle("End date", isOn: $limited) }
        if limited || edit.kind == .weekends {
            DatePicker("Ends", selection: $ends, displayedComponents: .date)
        }
    }

    @ViewBuilder private var schedule: some View {
        Picker("Frequency", selection: $frequency) {
            Text("Daily").tag(0)
            Text("Weekly").tag(1)
            Text("Monthly").tag(2)
        }
        if frequency == 1 {
            let labels = Calendar(identifier: .iso8601).weekdaySymbols
            ForEach(1...7, id: \.self) { index in
                Toggle(
                    labels[index % 7],
                    isOn: Binding(
                        get: { weekdays.contains(index) },
                        set: { if $0 { weekdays.insert(index) } else { weekdays.remove(index) } }))
            }
        } else if frequency == 2 {
            LabeledContent("Day of month") {
                Text(monthDay, format: .number)
                Stepper("Day of month", value: $monthDay, in: 1...31).labelsHidden()
            }
        }
    }

    private func load() {
        currency = request.currency
        starts = MacWorkDraft.date(request.today) ?? Date()
        ends = starts
        guard let row = edit.row else { return }
        name = row.name
        let book = edit.life.book
        switch edit.kind {
        case .shopping:
            if let list = book.shoppingLists.first(where: { $0.id == row.id }) {
                currency = list.currency
                note = list.note ?? ""
            }
        case .jobs: currency = book.jobs.first { $0.id.rawValue == row.id }?.currency
        case .items:
            if let item = book.ownedItems.first(where: { $0.id.rawValue == row.id }) {
                quantity = input.text(item.quantity)
                dated = item.acquired != nil
                starts = item.acquired.flatMap(MacWorkDraft.date) ?? starts
                limited = item.lastDay != nil
                ends = item.lastDay.flatMap(MacWorkDraft.date) ?? ends
            }
        case .weekends:
            if let window = book.weekendWindows.first(where: { $0.id == row.id }) {
                starts = MacWorkDraft.date(window.dates.start) ?? starts
                ends = MacWorkDraft.date(window.dates.end) ?? ends
                amount = input.text(window.budget?.amount)
                currency = window.budget?.currency ?? request.currency
            }
        case .habits:
            if let habit = book.habits.first(where: { $0.id.rawValue == row.id }) {
                currency = habit.currency
                starts = MacWorkDraft.date(habit.starts) ?? starts
                limited = habit.ends != nil
                ends = habit.ends.flatMap(MacWorkDraft.date) ?? starts
                amount = input.text(habit.baseline?.amount)
                loadSchedule(habit.schedule)
            }
        }
    }

    private func loadSchedule(_ schedule: RecurrenceSchedule) {
        switch schedule {
        case .weekly(_, let days): frequency = 1; weekdays = days
        case .monthly(_, let day): frequency = 2; monthDay = day
        default: frequency = 0
        }
    }

    private var rule: RecurrenceSchedule {

        switch frequency {
        case 1: .weekly(every: 1, weekdays: weekdays)
        case 2: .monthly(every: 1, day: monthDay)
        default: .daily(every: 1)
        }
    }

    private var fieldIssue: Text? {
        if DomainText.label(name, maximumLength: 80) == nil { return Text("Enter a name up to 80 characters.") }
        guard let currency else { return Text("Choose a currency in Currency.") }
        let ranged =
            edit.kind == .weekends || (edit.kind == .habits && limited) || (edit.kind == .items && dated && limited)
        if ranged, starts > ends { return Text("The end date is before the start date.") }
        switch edit.kind {
        case .shopping:
            if edit.life.book.shoppingLists.first(where: { $0.id == edit.row?.id })?.pendingCheckout != nil {
                return Text("Finish the checkout before you edit this list.")
            }
        case .items:
            do { _ = try input.number(quantity) } catch {
                return Text("Enter a number of zero or more in Quantity.")
            }
            if limited, !dated, var item = edit.life.book.ownedItems.first(where: { $0.id.rawValue == edit.row?.id }),
                let read = ledger.read
            {
                item.acquired = nil
                item.lastDay = MacFinancialDateText.localDay(ends)
                if NativeOwnedItems.endsBeforePurchase(item, ledger: read.ledger) {
                    return Text("The last day is before the purchase date.")
                }
            }
        case .weekends, .habits:
            let label = edit.kind == .weekends ? Text("Budget") : Text("Usual cost")
            if !amount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                let found = MacFormIssue.amount(
                    amount, in: label, currency: currency, locale: locale, allowsZero: true)
            {
                return found
            }
            if edit.kind == .habits, frequency == 1, weekdays.isEmpty { return Text("Choose at least one weekday.") }
        case .jobs: break
        }
        return nil
    }

    private func save() async {
        if let fieldIssue { issue = fieldIssue; return }
        saving = true
        defer { saving = false }
        let id = edit.row?.id ?? UUID()
        let accepted = await ledger.updateLife(edit.life) { book in
            try change(&book, id: id)
        }
        if accepted {
            saved(id)
            dismiss()
        } else {
            issue = Text("The change could not be saved.")
        }
    }

}

private extension MacLifeEditor {
    func change(_ book: inout NativeLifeBook, id: UUID) throws {
        guard let currency, let label = DomainText.label(name, maximumLength: 80),
            let first = MacFinancialDateText.localDay(starts), let last = MacFinancialDateText.localDay(ends)
        else { throw DomainValidationError.invalidValue("life entry") }
        switch edit.kind {
        case .jobs:
            if let index = book.jobs.firstIndex(where: { $0.id.rawValue == id }) {
                book.jobs[index].name = label
            } else {
                book.jobs.append(.init(id: .init(id), name: label, currency: currency, createdAt: Date()))
            }
        case .shopping:
            var value =
                book.shoppingLists.first { $0.id == id }
                ?? NativeShoppingList(id: id, name: label, currency: currency, createdAt: Date())
            guard value.pendingCheckout == nil else { throw DomainValidationError.conflict }
            value.name = label
            value.note = note.isEmpty ? nil : note
            book.shoppingLists.replace(value)
        case .weekends:
            let range = try FinancialDateRange(start: first, end: last)
            var value =
                book.weekendWindows.first { $0.id == id }
                ?? NativeWeekendWindow(id: id, name: label, dates: range)
            value.name = label
            value.dates = range
            value.budget = try input.money(amount, currency)
            book.weekendWindows.replace(value)
        case .items:
            var value =
                book.ownedItems.first { $0.id.rawValue == id }
                ?? NativeOwnedItem(id: .init(id), name: label, createdAt: Date())
            value.name = label
            value.acquired = dated ? first : nil
            value.lastDay = limited ? last : nil
            value.quantity = try input.number(quantity)
            book.ownedItems.replace(value)
        case .habits:
            var value =
                book.habits.first { $0.id.rawValue == id }
                ?? NativeHabit(
                    id: .init(id), name: label, schedule: rule, starts: first,
                    currency: currency, createdAt: Date())
            value.name = label
            value.schedule = rule
            value.starts = first
            value.ends = limited ? last : nil
            value.baseline = try input.money(amount, currency)
            book.habits.replace(value)
        }
    }
}

private extension Array where Element: Identifiable {
    mutating func replace(_ element: Element) {
        if let index = firstIndex(where: { $0.id == element.id }) { self[index] = element } else { append(element) }
    }
}
