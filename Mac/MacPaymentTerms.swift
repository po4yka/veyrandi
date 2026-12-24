import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct MacPaymentTerms {
    enum Frequency { case once, daily, weekly, monthly, yearly, interval }

    var category: EntityID<VeyrandiCore.Category>?
    var direction = ObligationDirection.payable
    var isIncome: Bool { direction == .receivable }
    var estimate = false
    var note = ""
    var frequency = Frequency.once
    var interval = 1
    var weekdays: Set<Int> = []
    var day: Int?
    var month: Int?
    var missing = MissingDayPolicy.lastValidDay
    var zone = TimeZone.current.identifier

    mutating func load(_ input: NativeRepeatingPaymentInput) {
        direction = input.direction
        category = input.category?.id
        estimate = input.isEstimate
        note = input.note ?? ""
        missing = input.missingDay
        zone = input.timeZoneIdentifier
        guard input.repeats else { return }
        switch input.schedule {
        case .daily(let count): frequency = .daily; interval = count
        case .weekly(let count, let days): frequency = .weekly; interval = count; weekdays = days
        case .monthly(let count, let date): frequency = .monthly; interval = count; day = date
        case .yearly(let count, let value, let date): frequency = .yearly; interval = count; month = value; day = date
        case .interval(let days): frequency = .interval; interval = days
        }
    }

    func schedule(_ first: FinancialDate) -> RecurrenceSchedule {
        switch frequency {
        case .once: .daily(every: 1)
        case .daily: .daily(every: interval)
        case .weekly:
            .weekly(every: interval, weekdays: weekdays.isEmpty ? [NativeStoryMonth.weekday(of: first)] : weekdays)
        case .monthly: .monthly(every: interval, day: day ?? first.day)
        case .yearly: .yearly(every: interval, month: month ?? first.month, day: day ?? first.day)
        case .interval: .interval(days: interval)
        }
    }
}

struct MacPaymentFields: View {
    @Binding var terms: MacPaymentTerms
    let book: LedgerBook
    let start: Date
    let editing: Bool
    @Environment(\.locale) private var locale

    var body: some View {
        Toggle("Estimated amount", isOn: $terms.estimate)
        Picker("Category", selection: $terms.category) {
            Text("None").tag(EntityID<VeyrandiCore.Category>?.none)
            ForEach(categories, id: \.id) {
                Text(verbatim: $0.name).tag(Optional($0.id))
            }
        }
        TextField("Note", text: $terms.note, axis: .vertical)
        Picker("Repeat", selection: $terms.frequency) {
            if !editing { Text("Once").tag(MacPaymentTerms.Frequency.once) }
            Text("Daily").tag(MacPaymentTerms.Frequency.daily)
            Text("Weekly").tag(MacPaymentTerms.Frequency.weekly)
            Text("Monthly").tag(MacPaymentTerms.Frequency.monthly)
            Text("Yearly").tag(MacPaymentTerms.Frequency.yearly)
            Text("Fixed days").tag(MacPaymentTerms.Frequency.interval)
        }
        if terms.frequency != .once {
            Stepper(value: $terms.interval, in: 1...1000) {
                LabeledContent("Repeat every", value: terms.interval.formatted(.number.locale(locale)))
            }
            if let first = MacFinancialDateText.localDay(start) {
                options(first)
            }
            Picker("Time zone", selection: $terms.zone) {
                ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { Text(verbatim: $0).tag($0) }
                if !TimeZone.knownTimeZoneIdentifiers.contains(terms.zone) {
                    Text(verbatim: terms.zone).tag(terms.zone)
                }
            }
        }
    }

    private var categories: [VeyrandiCore.Category] {
        let side: CategoryApplicability = terms.isIncome ? .income : .expense
        return book.catalog.categories.filter {
            $0.metadata.state.isActive && ($0.applicability == .both || $0.applicability == side)
        }
    }

    @ViewBuilder private func options(_ first: FinancialDate) -> some View {
        if terms.frequency == .weekly {
            ForEach(1...7, id: \.self) { day in
                Toggle(isOn: weekday(day, first: first)) { Text(verbatim: weekdayName(day)) }
            }
        }
        if terms.frequency == .yearly {
            Stepper(value: Binding(get: { terms.month ?? first.month }, set: { terms.month = $0 }), in: 1...12) {
                LabeledContent("Month", value: (terms.month ?? first.month).formatted(.number.locale(locale)))
            }
        }
        if terms.frequency == .monthly || terms.frequency == .yearly {
            Stepper(value: Binding(get: { terms.day ?? first.day }, set: { terms.day = $0 }), in: 1...31) {
                LabeledContent("Day of month", value: (terms.day ?? first.day).formatted(.number.locale(locale)))
            }
            if (terms.day ?? first.day) > 28 {
                Picker("Missing day", selection: $terms.missing) {
                    Text("Last valid day").tag(MissingDayPolicy.lastValidDay)
                    Text("Skip missing day").tag(MissingDayPolicy.skip)
                }
            }
        }
    }

    private func weekdayName(_ day: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        return calendar.weekdaySymbols[day % 7]
    }

    private func weekday(_ day: Int, first: FinancialDate) -> Binding<Bool> {
        let initial = NativeStoryMonth.weekday(of: first)
        return Binding(
            get: { terms.weekdays.isEmpty ? day == initial : terms.weekdays.contains(day) },
            set: { selected in
                if terms.weekdays.isEmpty { terms.weekdays = [initial] }
                if selected {
                    terms.weekdays.insert(day)
                } else if terms.weekdays.count > 1 {
                    terms.weekdays.remove(day)
                }
            })
    }
}
