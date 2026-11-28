#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeRepeatFrequency: String, CaseIterable, Identifiable {
        case never = "Does not repeat", weekly = "Weekly", monthly = "Monthly", yearly = "Yearly"
        var id: String { rawValue }

        init(_ schedule: RecurrenceSchedule) {
            switch schedule {
            case .weekly: self = .weekly
            case .yearly: self = .yearly
            default: self = .monthly
            }
        }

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
            case .monthly, .never: return .monthly(every: 1, day: start.day)
            case .yearly: return .yearly(every: 1, month: start.month, day: start.day)
            }
        }
    }

    struct NativePlannedPaymentSeed {
        let amount: Money?
        let unit: EntityID<AccountUnit>?
        let category: EntityID<VeyrandiCore.Category>?
        let note: String
        let date: FinancialDate
    }

    struct NativeRepeatingPaymentForm: View {
        let original: EntityID<RepeatingPayment>?
        var seed: NativePlannedPaymentSeed?
        var onSaved: () -> Void = {}
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
        @State private var submission: NativeOccurrenceSubmission?
        @State private var name = ""
        @State private var nameDisplay = NativeRetainedNameInput()
        @State private var loadedSchedule: RecurrenceSchedule?
        @State private var loadedZone: String?
        @State private var loadedUnit: EntityID<AccountUnit>?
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
            ledger.book?.units.filter { $0.metadata.state.isActive || $0.id == loadedUnit } ?? []
        }
        private var categories: [VeyrandiCore.Category] {
            ledger.book?.catalog.categories.filter { $0.metadata.state.isActive && $0.applicability != .income } ?? []
        }
        private var currency: Currency? { units.first { $0.id == unitID }?.currency }

        var body: some View {
            NavigationStack {
                LumenForm {
                    formContent
                }
                .scrollDismissesKeyboard(.interactively)
                .navigationTitle(Text.shell(title))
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

        private var title: LocalizedStringKey {
            if original != nil { return frequency == .never ? "Edit planned payment" : "Edit repeating payment" }
            return seed == nil ? "New repeating payment" : "Planned payment"
        }

        private var frequencies: [NativeRepeatFrequency] {
            seed == nil ? NativeRepeatFrequency.allCases.filter { $0 != .never } : NativeRepeatFrequency.allCases
        }

        private var showsSchedule: Bool { original == nil || frequency != .never }

        @ViewBuilder private var formContent: some View {
            Section {
                TextField(text: nameText) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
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
            if showsSchedule { scheduleSection }
            Section {
                TextField(text: $note, axis: .vertical) { Text.shell("Note").foregroundStyle(Lumen.secondaryInk) }
            }
            if savedEarlier { Text.shell("The earlier save went through. Check the values.") }
            if invalid || submission?.failure != nil {
                Text.shell(failureKey).accessibilityIdentifier("native.repeating.failure")
            }

        }

        private var dateTitle: LocalizedStringKey {
            if frequency == .never { return "Date" }
            return original == nil ? "First payment" : "Change from"
        }

        private var scheduleSection: some View {
            Section {
                Picker(selection: $frequency) {
                    ForEach(frequencies) { value in
                        Text.shell(LocalizedStringKey(value.rawValue)).tag(value)
                    }
                } label: {
                    Text.shell("Repeats")
                }
                .accessibilityIdentifier("native.repeating.frequency")
                if let startDay {
                    NativeBudgetDatePicker(
                        title: dateTitle, selection: startBinding,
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

        private var accountBinding: Binding<EntityID<AccountUnit>?> {
            Binding {
                unitID
            } set: { next in
                let previous = currency
                unitID = next
                let loaded = original != nil && !typedFields.contains("native.repeating.amount")
                if seed != nil || loaded, currency != previous { amountText = "" }
            }
        }

        private var accountPicker: some View {
            Picker(selection: accountBinding) {
                ForEach(units, id: \.id) { unit in
                    if unit.metadata.state.isActive {
                        Text(verbatim: accountName(unit)).tag(Optional(unit.id))
                    } else {
                        Text.shell("Archived · \(accountName(unit))").tag(Optional(unit.id))
                    }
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
            let label = NativeRecordedRead.value("repeating payment form account label") {
                try NativeAccountUnitLabel.text(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale)
            }
            return label ?? Localizer(locale: locale)("Unavailable")
        }

    }

    extension NativeRepeatingPaymentForm {
        private func load() {
            guard !loaded else { return }
            loaded = true
            submission = NativeOccurrenceSubmission(ledger: ledger)
            start = referenceDate ?? Date()
            unitID = units.first?.id
            if let seed { apply(seed) }
            guard let original, let book = ledger.book,
                let input = NativeRecordedRead.value(
                    "repeating payment form edit input",
                    { try NativeOccurrenceCommands.editInput(original, in: book) }),
                let first = NativeFinancialDay.display(input.start)
            else { return }
            name = input.name
            amountText = LocalizedMoneyInput.text(input.amount, locale: locale)
            isEstimate = input.isEstimate
            unitID = input.account.id
            loadedUnit = input.account.id
            categoryID = input.category?.id
            note = input.note ?? ""
            frequency = input.repeats ? .init(input.schedule) : .never
            loadedSchedule = input.schedule
            loadedZone = input.timeZoneIdentifier
            missingDay = input.missingDay
            earliest = first
            start = input.repeats ? max(start, first) : first
        }

        private func apply(_ seed: NativePlannedPaymentSeed) {
            frequency = .never
            earliest = start
            if let date = NativeFinancialDay.display(seed.date) { start = max(start, date) }
            if units.contains(where: { $0.id == seed.unit }) { unitID = seed.unit }
            if categories.contains(where: { $0.id == seed.category }) { categoryID = seed.category }
            guard !hidden else { return }
            note = seed.note
            if let amount = seed.amount { amountText = LocalizedMoneyInput.text(amount, locale: locale) }
        }

        private func save() async {
            guard let submission else { return }
            savedEarlier = false
            switch await submission.clear() {
            case .saved:
                if original == nil {
                    onSaved()
                    dismiss()
                } else {
                    savedEarlier = true
                }
                return
            case .blocked: return
            case .cleared: break
            }
            guard let prepared = prepare() else { invalid = true; return }
            invalid = false
            if await submission.submit(prepared, at: Date()) {
                onSaved()
                dismiss()
            }
        }

        private func prepare() -> NativeOccurrencePrepared? {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, let read = ledger.financialRead, let startDay, let currency, let unitID,
                let schedule = frequency.schedule(keeping: loadedSchedule, start: startDay),
                let amount = LocalizedMoneyInput.money(amountText, currency: currency, locale: locale)
            else { return nil }
            let space = ledger.spaceID
            var input = NativeRepeatingPaymentInput(
                spaceID: space, name: trimmed, amount: amount, isEstimate: isEstimate,
                account: .init(spaceID: space, id: unitID), category: categoryID.map { .init(spaceID: space, id: $0) },
                note: note.isEmpty ? nil : note, schedule: schedule, missingDay: missingDay, start: startDay,
                timeZoneIdentifier: loadedZone ?? TimeZone.current.identifier)
            input.repeats = frequency != .never
            let stamp = NativeOccurrenceStamp(
                operationID: UUID(), deviceID: ledger.deviceID, instant: Date())
            do {
                if let original {
                    input.id = original
                    return try NativeOccurrenceCommands.saveThisAndLater(input, read: read, stamp: stamp)
                }
                return try NativeOccurrenceCommands.save(input, read: read, stamp: stamp)
            } catch {
                NativeFailureLog.record("repeating payment form prepare", error)
                return nil
            }
        }
    }
#endif
