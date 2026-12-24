import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacWeekendDetail: View {
    let window: NativeWeekendWindow
    let read: FinancialEngineRead
    let request: MacReport.Request

    var body: some View {
        LabeledContent("Starts") { MacFinancialDateText(day: window.dates.start) }
        LabeledContent("Ends") { MacFinancialDateText(day: window.dates.end) }
        if let totals = NativeWeekendSpending.readIfAvailable(
            window, read: read, today: request.today, currency: request.currency, rates: request.preferences.activeRates
        ) {
            LabeledContent("Spent") { LumenMoneyText(money: totals.recorded, size: .row) }
            if let budget = totals.budget {
                LabeledContent("Budget") { LumenMoneyText(money: budget, size: .row) }
                LabeledContent("Left") { LumenMoneyText(money: totals.remaining, size: .row) }
            }
        } else {
            Text("Some exchange rates are missing.")
        }
    }
}

struct MacHabitDetail: View {
    let ledger: MacLedger
    let life: MacLife
    let habit: NativeHabit
    let read: FinancialEngineRead
    let request: MacReport.Request
    @State private var failed = false
    @State private var more = 28
    @State private var pauseStart = Date()
    @State private var pauseEnd = Date()

    var body: some View {
        if let result = NativeHabitRecords.summaryIfAvailable(habit, read: read, cutoff: request.today) {
            Section {
                LabeledContent("Avoided") { Text(result.avoided, format: .number) }
                LabeledContent("Consumed") { Text(result.consumed, format: .number) }
                LabeledContent("Unknown") { Text(result.unknown, format: .number) }
                LabeledContent("Current streak") { Text(result.currentStreak, format: .number) }
                LabeledContent("Longest streak") { Text(result.longestStreak, format: .number) }
                LabeledContent("Avoided cost") {
                    LumenMoneyText(money: result.avoidedCost, size: .row, estimated: true)
                }
            }
            Section("History") {
                ForEach(Array(result.slots.suffix(more).reversed()), id: \.self) { slot in
                    HStack {
                        MacFinancialDateText(day: slot)
                        Spacer()
                        Menu(label(slot)) {
                            Button("Avoided") { record(.avoided(estimate: habit.baseline), slot: slot) }
                            Button("Consumed") { record(.consumed(actual: nil), slot: slot) }
                            let sources = NativeHabitRecords.actualSources(
                                for: habit, slot: slot, in: read.ledger, today: request.today)
                            MacRecordLinkMenu(sources: sources, book: read.ledger) { link in
                                record(.consumed(actual: link.event), slot: slot)
                            }
                            Button("Clear") { record(nil, slot: slot) }
                        }.fixedSize()
                    }
                }
                if result.slots.count > more { Button("Show more") { more += 28 } }
            }
        } else {
            Text("Unavailable")
        }
        Section("Pauses") {
            ForEach(habit.pauses, id: \.self) { range in
                HStack {
                    MacFinancialDateText(day: range.start)
                    MacFinancialDateText(day: range.end)
                    Spacer()
                    Button("Remove") { pause { $0.removeAll { $0 == range } } }
                }
            }
            DatePicker("Starts", selection: $pauseStart, displayedComponents: .date)
            DatePicker("Ends", selection: $pauseEnd, displayedComponents: .date)
            Button("Add pause") {
                guard let first = MacFinancialDateText.localDay(pauseStart),
                    let last = MacFinancialDateText.localDay(pauseEnd),
                    let range = FinancialDateRange(checkedStart: first, end: last)
                else { failed = true; return }
                pause { $0.append(range) }
            }
        }
        .alert("Check the dates and the habit schedule.", isPresented: $failed) { Button("Close", role: .cancel) {} }
    }

    private func label(_ day: FinancialDate) -> LocalizedStringKey {
        switch habit.outcome(on: day) {
        case .avoided: "Avoided"
        case .consumed(let event): event == nil ? "Consumed" : "Linked"
        case nil: "Unknown"
        }
    }

    private func record(_ outcome: NativeHabitOutcome?, slot: FinancialDate) {
        Task { failed = !(await ledger.updateLife(life) { try $0.setOutcome(outcome, slot: slot, habitID: habit.id) }) }
    }

    private func pause(_ action: @escaping (inout [FinancialDateRange]) -> Void) {
        Task {
            failed =
                !(await ledger.updateLife(life) { book in
                    guard let index = book.habits.firstIndex(where: { $0.id == habit.id }) else {
                        throw DomainValidationError.conflict
                    }
                    action(&book.habits[index].pauses)
                })
        }
    }
}

struct MacOwnedDetail: View {
    let ledger: MacLedger
    let life: MacLife
    let item: NativeOwnedItem
    let read: FinancialEngineRead
    let request: MacReport.Request
    @State private var failed = false
    @State private var draft: MacWarrantyDraft?

    var body: some View {
        LabeledContent("Quantity") { Text(item.quantity.decimalValue, format: .number) }
        if let acquired = item.acquired {
            LabeledContent("Purchase date") { MacFinancialDateText(day: acquired) }
        }
        if let last = item.lastDay {
            LabeledContent("Last day") { MacFinancialDateText(day: last) }
        }
        if NativeOwnedItems.endsBeforePurchase(item, ledger: read.ledger) {
            Text("The last day is before the purchase date.")
        }
        Section("Purchase") {
            if let link = item.purchase {
                MacLinkedRecord(link: link, book: read.ledger)
                Button("Unlink") { change { $0.purchase = nil } }
            }
            let sources = NativeOwnedItems.purchaseSources(in: read.ledger, today: request.today)
            MacRecordLinkMenu(sources: sources, book: read.ledger) { link in change { $0.purchase = link } }
            if let purchase = NativeOwnedItems.purchase(item, ledger: read.ledger) {
                Menu("Hours of work") {
                    ForEach(life.book.jobs.filter { !$0.archived }) { job in
                        Button(job.name) { change { $0.hoursJob = job.id } }
                    }
                    Button("Clear") { change { $0.hoursJob = nil } }
                }
                if let job = life.book.jobs.first(where: { $0.id == item.hoursJob }) {
                    LabeledContent(job.name) {
                        if case .hours(let value, _, _)? = NativeWorkRecords.purchaseHoursIfAvailable(
                            for: purchase.amount, job: job, on: purchase.day),
                            let hours = value.quantizedValueIfRepresentable(using: .hundredths)
                        {
                            Text(hours.decimalValue, format: .number)
                        } else {
                            Text("Unavailable")
                        }
                    }
                }
            }
        }
        Section("Warranty") {
            if let warranty = item.warranty {
                LabeledContent("Starts") { MacFinancialDateText(day: warranty.starts) }
                if let day = warranty.expires { LabeledContent("Ends") { MacFinancialDateText(day: day) } }
                Text(verbatim: warranty.conditions)
                let status = NativeOwnedItems.warrantySummaryIfAvailable(item, read: read, cutoff: request.today)
                switch status?.status {
                case .expired: Text("Expired")
                case .notStarted: Text("Not started")
                case .openEnded: Text("No end date")
                case .inDateRange:
                    LabeledContent("Days left") { Text(status?.daysRemaining ?? 0, format: .number) }
                default: Text("Unavailable")
                }
            }
            Button("Edit warranty") { draft = .init(life: life, item: item) }
        }
        .sheet(item: $draft) { current in
            MacWarrantyEditor(ledger: ledger, draft: current).modifier(MacSheetPrivacy())
        }
        .alert("Changes were not saved", isPresented: $failed) { Button("Close", role: .cancel) {} }
    }

    private func change(_ apply: @escaping (inout NativeOwnedItem) -> Void) {
        Task {
            failed =
                !(await ledger.updateLife(life) { book in
                    guard let index = book.ownedItems.firstIndex(where: { $0.id == item.id }) else {
                        throw DomainValidationError.conflict
                    }
                    apply(&book.ownedItems[index])
                })
        }
    }
}

struct MacWarrantyDraft: Identifiable {
    let id = UUID()
    let life: MacLife
    let item: NativeOwnedItem
}

struct MacWarrantyEditor: View {
    let ledger: MacLedger
    let draft: MacWarrantyDraft
    @Environment(\.dismiss) private var dismiss
    @State private var start = Date()
    @State private var end = Date()
    @State private var limited = false
    @State private var conditions = ""
    @State private var issue: Text?
    @State private var removing = false

    var body: some View {
        VStack {
            Form {
                DatePicker("Starts", selection: $start, displayedComponents: .date)
                Toggle("End date", isOn: $limited)
                if limited { DatePicker("Ends", selection: $end, displayedComponents: .date) }
                TextField("Conditions", text: $conditions, axis: .vertical).lineLimit(2...6)
            }.formStyle(.grouped)
            if let issue { issue }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                if draft.item.warranty != nil {
                    Button("Remove", role: .destructive) { removing = true }
                        .confirmationDialog("Remove the warranty?", isPresented: $removing) {
                            Button("Remove", role: .destructive) { save(remove: true) }
                        }
                }
                Spacer()
                Button("Save") { save(remove: false) }.keyboardShortcut(.defaultAction)
            }.padding()
        }.frame(width: 420, height: 340)
            .onAppear {
                let warranty = draft.item.warranty
                start = (warranty?.starts ?? draft.item.acquired).flatMap(MacWorkDraft.date) ?? start
                end = warranty?.expires.flatMap(MacWorkDraft.date) ?? start
                limited = warranty?.expires != nil
                conditions = warranty?.conditions ?? ""
            }
    }

    private func save(remove: Bool) {
        guard let day = MacFinancialDateText.localDay(start) else {
            issue = Text("Choose a date in Starts."); return
        }
        if limited, let last = MacFinancialDateText.localDay(end),
            let found = MacFormIssue.dates(start: day, end: last)
        {
            issue = found; return
        }
        let previous = draft.item.warranty
        let warranty = NativeWarranty(
            id: previous?.id ?? .init(), starts: day,
            expires: limited ? MacFinancialDateText.localDay(end) : nil, conditions: conditions,
            reminderDaysBefore: limited ? previous?.reminderDaysBefore : nil)
        Task {
            let saved = await ledger.updateLife(draft.life) { book in
                guard let index = book.ownedItems.firstIndex(where: { $0.id == draft.item.id }) else {
                    throw DomainValidationError.conflict
                }
                book.ownedItems[index].warranty = remove ? nil : warranty
            }
            if saved { dismiss() } else { issue = Text("The change could not be saved.") }
        }
    }
}
