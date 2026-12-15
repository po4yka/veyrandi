import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension NativeSubscriptionFields {
    var invalidWebsite: Bool {
        !website.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !SubscriptionProfile.isValidWebsite(website)
    }
}

struct MacSubscriptionFields: View {
    @Binding var fields: NativeSubscriptionFields
    let book: LedgerBook
    @Environment(\.locale) private var locale

    var body: some View {
        Section("Schedule") {
            effectiveDate
            Picker("Repeat", selection: $fields.cycle) {
                ForEach(SubscriptionCycle.allCases, id: \.self) { Text(LocalizedStringKey($0.rawValue)).tag($0) }
            }
            Stepper(value: $fields.interval, in: 1...1000) {
                LabeledContent("Interval", value: fields.interval.formatted())
            }
            schedule
            DisclosureGroup("Schedule options") {
                date("Anchor date", $fields.anchor)
                if fields.original == nil { date("Horizon end", $fields.horizonEnd) }
                Toggle("Fixed term", isOn: $fields.fixedTerm)
                if fields.fixedTerm { date("Terms end", $fields.end) }
                Picker("Time zone", selection: $fields.timeZoneIdentifier) {
                    ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { Text(verbatim: $0).tag($0) }
                    if !TimeZone.knownTimeZoneIdentifiers.contains(fields.timeZoneIdentifier) {
                        Text(verbatim: fields.timeZoneIdentifier).tag(fields.timeZoneIdentifier)
                    }
                }
            }
            if fields.original == nil { access }
        }
        DisclosureGroup("Details") { profile }
    }

    @ViewBuilder private var effectiveDate: some View {
        if fields.original != nil && !fields.reactivating {
            Picker("Apply from", selection: $fields.applyFrom) {
                Text("Next charge").tag(NativeSubscriptionApplyFrom.nextCharge)
                Text("Today").tag(NativeSubscriptionApplyFrom.today)
                Text("On a date").tag(NativeSubscriptionApplyFrom.date)
            }
            if fields.applyFrom == .date { date("Date", $fields.start) }
        } else {
            date("Start date", $fields.start)
                .onChange(of: fields.start) { old, day in
                    if fields.anchor == old { fields.anchor = day }
                    if fields.scheduleDay == old.day { fields.scheduleDay = day.day }
                    if fields.scheduleMonth == old.month { fields.scheduleMonth = day.month }
                    if fields.weekdays == [NativeStoryMonth.weekday(of: old)] {
                        fields.weekdays = [NativeStoryMonth.weekday(of: day)]
                    }
                    if fields.horizonEnd == old.addingDaysIfInRange(364) {
                        fields.horizonEnd = day.addingDaysIfInRange(364) ?? day
                    }
                }
        }
    }

    @ViewBuilder private var schedule: some View {
        if fields.cycle == .monthly || fields.cycle == .yearly {
            Stepper(value: $fields.scheduleDay, in: 1...31) {
                LabeledContent("Day of month", value: fields.scheduleDay.formatted())
            }
            if fields.scheduleDay > 28 {
                Picker("Missing day", selection: $fields.missingDay) {
                    Text("Last valid day").tag(MissingDayPolicy.lastValidDay)
                    Text("Skip missing day").tag(MissingDayPolicy.skip)
                }
            }
        }
        if fields.cycle == .yearly {
            Stepper(value: $fields.scheduleMonth, in: 1...12) {
                LabeledContent("Month", value: fields.scheduleMonth.formatted())
            }
        }
        if fields.cycle == .weekly {
            ForEach(1...7, id: \.self) { day in
                Toggle(
                    isOn: Binding(
                        get: { fields.weekdays.contains(day) },
                        set: { flag in
                            if flag { fields.weekdays.insert(day) } else { fields.weekdays.remove(day) }
                        })
                ) { Text(verbatim: weekday(day)) }
            }
        }
    }

    private func weekday(_ day: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        return calendar.weekdaySymbols[day % 7]
    }

    @ViewBuilder private var access: some View {
        Picker("Access", selection: $fields.accessKind) {
            Text("None").tag(ServiceIntervalKind?.none)
            Text("Trial").tag(Optional(ServiceIntervalKind.trial))
            Text("Prepaid").tag(Optional(ServiceIntervalKind.prepaid))
            Text("Active").tag(Optional(ServiceIntervalKind.active))
            Text("Grace").tag(Optional(ServiceIntervalKind.grace))
        }
        if fields.accessKind != nil {
            date("Access starts", $fields.accessStart)
            date("Access ends", $fields.accessEnd)
        }
    }

    @ViewBuilder private var profile: some View {
        Picker("Subscription type", selection: $fields.kind) {
            ForEach(SubscriptionKind.allCases, id: \.self) { Text($0.macLabel).tag($0) }
        }
        Picker("Category", selection: $fields.category) {
            Text("None").tag(EntityID<VeyrandiCore.Category>?.none)
            ForEach(
                book.catalog.categories.filter { $0.metadata.state.isActive && $0.applicability != .income }, id: \.id
            ) {
                Text(verbatim: $0.name).tag(Optional($0.id))
            }
        }
        Picker("Paid from", selection: $fields.paymentAccount) {
            Text("None").tag(EntityID<Account>?.none)
            ForEach(book.accounts.filter { $0.metadata.state.isActive }, id: \.id) {
                Text(verbatim: $0.name).tag(Optional($0.id))
            }
        }
        Picker("Remind me", selection: $fields.reminder) {
            Text("Standard (1 day before)").tag(SubscriptionReminder.standard)
            Text("Off").tag(SubscriptionReminder.off)
            Text("On the day").tag(SubscriptionReminder.daysBefore(0))
            ForEach([1, 2, 3, 7, 14, 30], id: \.self) { day in
                Text("\(day) days before").tag(SubscriptionReminder.daysBefore(day))
            }
        }
        TextField("Website", text: $fields.website).accessibilityIdentifier("subscriptionWebsite")
        if fields.invalidWebsite {
            Text("Use a secure website address, such as example.com.")
        }
    }

    private func date(_ label: LocalizedStringKey, _ day: Binding<FinancialDate>) -> some View {
        DatePicker(
            label,
            selection: Binding(
                get: { day.wrappedValue.macDate ?? Date() },
                set: { if let value = MacFinancialDateText.localDay($0) { day.wrappedValue = value } }),
            displayedComponents: .date)
    }
}

private extension SubscriptionKind {
    var macLabel: LocalizedStringKey {
        switch self {
        case .video: "Video"
        case .music: "Music"
        case .cloudStorage: "Cloud storage"
        case .mobile: "Mobile"
        case .internet: "Internet"
        case .software: "Software"
        case .learning: "Learning"
        case .fitness: "Fitness"
        case .food: "Food"
        case .transport: "Transport"
        case .insurance: "Insurance"
        case .other: "Other"
        }
    }
}
