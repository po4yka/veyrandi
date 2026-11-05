#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeRepeatFrequency: String, CaseIterable, Identifiable {
        case weekly = "Weekly", monthly = "Monthly", yearly = "Yearly"
        var id: String { rawValue }

        init(_ schedule: RecurrenceSchedule) {
            switch schedule {
            case .weekly: self = .weekly
            case .yearly: self = .yearly
            default: self = .monthly
            }
        }

        /// An edit that keeps the frequency keeps its day, so a new amount does not move the payments.
        func schedule(keeping kept: RecurrenceSchedule?, start: FinancialDate) -> RecurrenceSchedule? {
            if let kept, Self(kept) == self { return kept }
            return schedule(start: start)
        }

        func schedule(start: FinancialDate) -> RecurrenceSchedule? {
            switch self {
            case .weekly:
                guard let date = NativeFinancialDay.display(start) else { return nil }
                var calendar = Calendar(identifier: .iso8601)
                calendar.timeZone = .current
                let ordinal = calendar.ordinality(of: .weekday, in: .weekOfYear, for: date) ?? 1
                return .weekly(every: 1, weekdays: [ordinal])
            case .monthly: return .monthly(every: 1, day: start.day)
            case .yearly: return .yearly(every: 1, month: start.month, day: start.day)
            }
        }
    }

    /// Creates a rule, or changes it from a chosen day. Earlier payments keep what they were.
    struct NativeRepeatingPaymentForm: View {
        let original: EntityID<RepeatingPayment>?
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
        @State private var submission: NativeOccurrenceSubmission?
        @State private var name = ""
        @State private var nameDisplay = NativeRetainedNameInput()
        @State private var loadedSchedule: RecurrenceSchedule?
        @State private var savedEarlier = false
        @State private var amountText = ""
        @State private var isEstimate = false
        @State private var unitID: EntityID<AccountUnit>?
        @State private var categoryID: EntityID<VeyrandiCore.Category>?
        @State private var note = ""
        @State private var frequency = NativeRepeatFrequency.monthly
        @State private var missingDay = MissingDayPolicy.lastValidDay
        @State private var start = Date()
        @State private var earliest: Date?
        @State private var invalid = false
        @State private var loaded = false
        @State private var typedFields: Set<String> = []
        @FocusState private var focus: String?

        private var startDay: FinancialDate? { NativeFinancialDay.from(start) }
        private var units: [AccountUnit] {
            ledger.book?.units.filter { $0.metadata.state.isActive } ?? []
        }
        private var categories: [VeyrandiCore.Category] {
            ledger.book?.catalog.categories.filter { $0.metadata.state.isActive && $0.applicability != .income } ?? []
        }
        private var currency: Currency? { units.first { $0.id == unitID }?.currency }

        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        TextField(text: nameText) { Text.shell("Name") }
                            .focused($focus, equals: "native.repeating.name")
                            .accessibilityIdentifier("native.repeating.name")
                        NativeBudgetMoneyField(
                            label: Text.shell("Amount"), text: $amountText,
                            identifier: "native.repeating.amount", focused: $focus, typedFields: $typedFields)
                        Toggle(isOn: $isEstimate) { Text.shell("Estimated amount") }
                            .accessibilityIdentifier("native.repeating.estimate")
                        accountPicker
                        categoryPicker
                    }
                    Section {
                        Picker(selection: $frequency) {
                            ForEach(NativeRepeatFrequency.allCases) { value in
                                Text.shell(LocalizedStringKey(value.rawValue)).tag(value)
                            }
                        } label: {
                            Text.shell("Repeats")
                        }
                        .accessibilityIdentifier("native.repeating.frequency")
                        if let startDay {
                            NativeBudgetDatePicker(
                                title: original == nil ? "First payment" : "Change from", selection: startBinding,
                                day: startDay)
                        }
                        if frequency == .monthly, scheduleDay > 28 {
                            Picker(selection: $missingDay) {
                                Text.shell("Use the last day").tag(MissingDayPolicy.lastValidDay)
                                Text.shell("Skip that month").tag(MissingDayPolicy.skip)
                            } label: {
                                Text.shell("When the month has no such day")
                            }
                        }
                    }
                    Section {
                        TextField(text: $note, axis: .vertical) { Text.shell("Note") }
                    }
                    if savedEarlier { Text.shell("The earlier save went through. Check the values.") }
                    if invalid || submission?.failure != nil {
                        Text.shell(failureKey).accessibilityIdentifier("native.repeating.failure")
                    }
                }
                .scrollDismissesKeyboard(.interactively)
                .navigationTitle(Text.shell(original == nil ? "New repeating payment" : "Edit repeating payment"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            Task { if await submission?.abandon() != false { dismiss() } }
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(submission?.isSubmitting == true)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await save() }
                        } label: {
                            Text.shell("Save")
                        }
                        .disabled(submission?.isSubmitting == true || ledger.financialRead == nil)
                        .accessibilityIdentifier("native.repeating.save")
                    }
                }
            }
            .interactiveDismissDisabled(submission?.canClose == false || submission?.pending != nil)
            .task { load() }
        }

        private var failureKey: LocalizedStringKey {
            switch submission?.failure {
            case .unknownOutcome: "The save outcome is unknown. Retry the original command or check its outcome."
            case .conflict: "This payment changed. Check it and try again."
            case .some: "Could not save. Your entries remain available."
            case nil: "Check the name, the amount and the dates."
            }
        }

        private var startBinding: Binding<Date> {
            Binding(
                get: { start },
                set: { start = max($0, earliest ?? .distantPast) })
        }

        private var accountPicker: some View {
            Picker(selection: $unitID) {
                ForEach(units, id: \.id) { unit in
                    Text(verbatim: accountName(unit)).tag(Optional(unit.id))
                }
            } label: {
                Text.shell("Account")
            }
            .accessibilityIdentifier("native.repeating.account")
        }

        private var categoryPicker: some View {
            Picker(selection: $categoryID) {
                Text.shell("No category").tag(EntityID<VeyrandiCore.Category>?.none)
                ForEach(categories, id: \.id) { category in
                    Text(verbatim: category.name).tag(Optional(category.id))
                }
            } label: {
                Text.shell("Category")
            }
        }

        /// The day of the month that the saved rule uses.
        private var scheduleDay: Int {
            guard let startDay,
                case .monthly(_, let day)? = frequency.schedule(keeping: loadedSchedule, start: startDay)
            else { return 0 }
            return day
        }

        private var nameText: Binding<String> {
            Binding(
                get: { nameDisplay.text(name, hidden: hidden, focused: focus == "native.repeating.name") },
                set: { value in
                    guard
                        let replacement = nameDisplay.replace(
                            value, hidden: hidden, focused: focus == "native.repeating.name")
                    else { return }
                    name = replacement
                })
        }

        private func accountName(_ unit: AccountUnit) -> String {
            guard let book = ledger.book else { return Localizer(locale: locale)("Unavailable") }
            return
                (try? NativeAccountUnitLabel.text(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }

        private func load() {
            guard !loaded else { return }
            loaded = true
            submission = NativeOccurrenceSubmission(ledger: ledger)
            start = referenceDate ?? Date()
            unitID = units.first?.id
            guard let original, let book = ledger.book,
                let input = try? NativeOccurrenceCommands.editInput(original, in: book),
                let first = NativeFinancialDay.display(input.start)
            else { return }
            name = input.name
            amountText = LocalizedMoneyInput.text(input.amount, locale: locale)
            isEstimate = input.isEstimate
            unitID = input.account.id
            categoryID = input.category?.id
            note = input.note ?? ""
            frequency = .init(input.schedule)
            loadedSchedule = input.schedule
            missingDay = input.missingDay
            earliest = first
            start = max(start, first)
        }

        private func save() async {
            guard let submission else { return }
            // A new command from the current fields replaces one that failed.
            savedEarlier = false
            switch await submission.clear() {
            case .saved: savedEarlier = true; return
            case .blocked: return
            case .cleared: break
            }
            guard let prepared = prepare() else { invalid = true; return }
            invalid = false
            await submission.submit(prepared, at: Date())
            if submission.failure == nil { dismiss() }
        }

        private func prepare() -> NativeOccurrencePrepared? {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, let read = ledger.financialRead, let startDay, let currency, let unitID,
                let schedule = frequency.schedule(keeping: loadedSchedule, start: startDay),
                let amount = try? LocalizedMoneyInput.parse(amountText, currency: currency, locale: locale)
            else { return nil }
            let space = ledger.spaceID
            var input = NativeRepeatingPaymentInput(
                spaceID: space, name: trimmed, amount: amount, isEstimate: isEstimate,
                account: .init(spaceID: space, id: unitID), category: categoryID.map { .init(spaceID: space, id: $0) },
                note: note.isEmpty ? nil : note, schedule: schedule, missingDay: missingDay, start: startDay,
                timeZoneIdentifier: TimeZone.current.identifier)
            let stamp = NativeOccurrenceStamp(operationID: UUID(), deviceID: ledger.deviceID, instant: Date())
            if let original {
                input.id = original
                return try? NativeOccurrenceCommands.saveThisAndLater(input, read: read, stamp: stamp)
            }
            return try? NativeOccurrenceCommands.save(input, read: read, stamp: stamp)
        }
    }
#endif
