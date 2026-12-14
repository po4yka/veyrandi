#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRepeatingPaymentForm: View {
        let original: EntityID<RepeatingPayment>?
        var seed: NativePlannedPaymentSeed?
        var onSaved: () -> Void = {}
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dismiss) private var dismiss
        @State private var submission: NativeOccurrenceSubmission?
        @State private var name = ""
        @State private var nameDisplay = NativeRetainedNameInput()
        @State private var loadedSchedule: RecurrenceSchedule?
        @State private var loadedZone: String?
        @State private var loadedUnit: EntityID<AccountUnit>?
        @State private var savedEarlier = false
        @State private var drafts = NativeCurrencyDraft<String>()
        @State private var initial: [AnyHashable] = []
        @State private var discard = false
        @State private var amountText = ""
        @State private var isEstimate = false
        @State private var unitID: EntityID<AccountUnit>?
        @State private var categoryID: EntityID<VeyrandiCore.Category>?
        @State private var note = ""
        @State private var frequency = NativeRepeatFrequency.monthly
        @State private var missingDay = MissingDayPolicy.lastValidDay
        @State private var chosenStart: Date?
        @State private var earliest: Date?
        @State private var invalid = false
        @State private var loaded = false
        @State private var typedFields: Set<String> = []
        @FocusState private var focus: String?

        private var start: Date { chosenStart ?? ledger.now() }
        private var startDay: FinancialDate? { NativeFinancialDay.from(start) }
        private var units: [AccountUnit] {
            ledger.book?.units.filter { $0.metadata.state.isActive || $0.id == loadedUnit } ?? []
        }
        private var categories: [VeyrandiCore.Category] {
            ledger.book?.catalog.categories.filter { $0.metadata.state.isActive && $0.applicability != .income } ?? []
        }
        private var currency: Currency? { units.first { $0.id == unitID }?.currency }

        private var values: [AnyHashable] {
            [
                name, amountText, isEstimate, unitID as AnyHashable, categoryID as AnyHashable, note, frequency,
                missingDay, startDay as AnyHashable,
            ]
        }
        private var dirty: Bool { loaded && initial != values }

        var body: some View {
            NavigationStack {
                LumenForm { formContent }
                    .scrollDismissesKeyboard(.interactively)
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                if dirty || submission?.pending != nil { discard = true } else { dismiss() }
                            } label: {
                                Text.shell("Cancel")
                            }
                            .disabled(submission?.canClose == false)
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
            .interactiveDismissDisabled(dirty || submission?.canClose == false || submission?.pending != nil)
            .onChange(of: focus) {
                nameDisplay.reset(); typedFields.removeAll()
            }
            .onChange(of: hidden) {
                focus = nil; nameDisplay.reset(); typedFields.removeAll()
            }
            .onChange(of: values) { invalid = false }
            .alert(Text.shell("Discard these changes?"), isPresented: $discard) {
                Button(role: .destructive) {
                    Task { if await submission?.abandon() != false { dismiss() } }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
            .task { load() }
        }

        private var title: LocalizedStringKey {
            if original != nil { return frequency == .never ? "Edit planned payment" : "Edit repeating payment" }
            return seed == nil ? "New repeating payment" : "Planned payment"
        }

        private var frequencies: [NativeRepeatFrequency] {
            seed == nil ? NativeRepeatFrequency.allCases.filter { $0 != .never } : NativeRepeatFrequency.allCases
        }

        @ViewBuilder private var formContent: some View {
            Section {
                TextField(text: nameText) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                    .focused($focus, equals: "native.repeating.name")
                    .accessibilityIdentifier("native.repeating.name")
                NativeBudgetMoneyField(
                    label: Text.shell("Amount"), text: $amountText,
                    identifier: "native.repeating.amount", focused: $focus, typedFields: $typedFields,
                    currencyCode: currency?.code
                )
                .contentTransition(.opacity)
                .animation(reduceMotion || hidden ? nil : Motion.settle(Motion.fast), value: currency)
                Toggle(isOn: $isEstimate) { Text.shell("Estimated amount") }
                    .accessibilityIdentifier("native.repeating.estimate")
                accountPicker
                if !hidden { categoryPicker }
            } header: {
                Text.shell(title).font(.body.weight(.medium)).foregroundStyle(Color.primary)
                    .accessibilityAddTraits(.isHeader)
                if invalid {
                    Text.shell(failureKey).foregroundStyle(Color("OverviewNegative", bundle: .presentation))
                        .accessibilityIdentifier("native.repeating.failure")
                }
            }
            if original == nil || frequency != .never { scheduleSection }
            if !hidden {
                TextField(text: $note, axis: .vertical) { Text.shell("Note").foregroundStyle(Lumen.secondaryInk) }
            }
            if savedEarlier { Text.shell("The earlier save went through. Check the values.") }
            if submission?.failure != nil {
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
                    NativeBudgetDatePicker(title: dateTitle, selection: startBinding, day: startDay)
                    NativeScheduleWeek(selection: startBinding, earliest: earliest.flatMap(NativeFinancialDay.from))
                }
                if frequency == .monthly, scheduleDay > 28 {
                    Picker(selection: $missingDay) {
                        Text.shell("Use the last day").tag(MissingDayPolicy.lastValidDay)
                        Text.shell("Skip that month").tag(MissingDayPolicy.skip)
                    } label: {
                        Text.shell("When the month has no such day")
                    }
                }
                if !hidden, frequency != .never, loaded {
                    NativeScheduleLine(payment: input, editing: original != nil, ledger: ledger, date: referenceDate)
                }
            }
        }

    }

    extension NativeRepeatingPaymentForm {
        private var inputIssue: LocalizedStringKey? {
            if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Enter a name." }
            guard let currency else { return "Choose an account" }
            guard let money = LocalizedMoneyInput.money(amountText, currency: currency, locale: locale),
                money.isPositive
            else { return "Enter a positive amount." }
            return nil
        }

        private var failureKey: LocalizedStringKey {
            switch submission?.failure {
            case .unknownOutcome: "The save outcome is unknown. Retry the original command or check its outcome."
            case .conflict: "This payment changed. Check it and try again."
            case .some: "Could not save. Your entries remain available."
            case nil: inputIssue ?? "Check the payment date and schedule."
            }
        }

        private var startBinding: Binding<Date> {
            Binding(
                get: { start },
                set: { chosenStart = max($0, earliest ?? .distantPast) })
        }

        private var accountBinding: Binding<EntityID<AccountUnit>?> {
            Binding {
                unitID
            } set: { next in
                let previous = currency
                unitID = next
                if currency != previous {
                    focus = nil
                    amountText = drafts.change(from: previous, to: currency, current: amountText, empty: "")
                }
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
            return
                (NativeAccountUnitLabel.textIfInBook(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }

    }

    extension NativeRepeatingPaymentForm {
        private func load() {
            guard !loaded else { return }
            loaded = true
            defer { initial = values }
            submission = NativeOccurrenceSubmission(ledger: ledger)
            chosenStart = ledger.instant(referenceDate)
            unitID = units.first?.id
            if let seed { apply(seed) }
            guard let original, let book = ledger.book,
                let input = NativeOccurrenceCommands.editInputIfAvailable(original, in: book),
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
            chosenStart = input.repeats ? max(start, first) : first
        }

        private func apply(_ seed: NativePlannedPaymentSeed) {
            frequency = .never
            earliest = start
            if let date = NativeFinancialDay.display(seed.date) { chosenStart = max(start, date) }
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
            if inputIssue != nil {
                invalid = true
                focus =
                    name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? "native.repeating.name" : "native.repeating.amount"
                return
            }
            let prepared: NativeOccurrencePrepared
            do { prepared = try prepare() } catch { invalid = true; return }
            invalid = false
            if await submission.submit(prepared, at: ledger.now()) {
                onSaved()
                dismiss()
            }
        }

        private func input() throws -> NativeRepeatingPaymentInput {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, let startDay, let currency, let unitID,
                let schedule = frequency.schedule(keeping: loadedSchedule, start: startDay),
                let amount = LocalizedMoneyInput.money(amountText, currency: currency, locale: locale)
            else { throw NativeOccurrenceInputError.missing }
            let space = ledger.spaceID
            var input = NativeRepeatingPaymentInput(
                spaceID: space, name: trimmed, amount: amount, isEstimate: isEstimate,
                account: .init(spaceID: space, id: unitID), category: categoryID.map { .init(spaceID: space, id: $0) },
                note: note.isEmpty ? nil : note, schedule: schedule, missingDay: missingDay, start: startDay,
                timeZoneIdentifier: loadedZone ?? TimeZone.current.identifier)
            input.repeats = frequency != .never
            if let original { input.id = original }
            return input
        }

        private func prepare() throws -> NativeOccurrencePrepared {
            guard let read = ledger.financialRead else { throw NativeOccurrenceInputError.missing }
            let input = try input()
            let stamp = NativeOccurrenceStamp(
                operationID: UUID(), deviceID: ledger.deviceID, instant: ledger.now())
            return original == nil
                ? try NativeOccurrenceCommands.save(input, read: read, stamp: stamp)
                : try NativeOccurrenceCommands.saveThisAndLater(input, read: read, stamp: stamp)
        }
    }
#endif
