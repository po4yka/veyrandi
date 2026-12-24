#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeWarrantyForm: View {
        let session: NativeLifeSession
        let item: NativeOwnedItem
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.dismiss) var dismiss
        @State var starts: Date
        @State private var hasEnd = true
        @State var expires: Date
        @State var conditions = ""
        @State private var remind = false
        @State var days = 30
        @State var error: String.LocalizationValue?

        init(session: NativeLifeSession, item: NativeOwnedItem, now: Date) {
            self.session = session
            self.item = item
            _starts = State(initialValue: now)
            _expires = State(initialValue: now)
        }

        private func draftValues() -> [AnyHashable] {
            [starts, hasEnd, expires, conditions, remind, days]
        }

        var body: some View {
            NativeLifeFormFrame(
                draft: draftValues, prepare: fill,
                title: item.warranty == nil ? "Add warranty terms" : "Edit warranty terms", session: session,
                error: error, identifier: "native.life.warranty.save", save: save
            ) {
                DatePicker(selection: $starts, displayedComponents: .date) { Text.shell("Starts") }
                    .accessibilityIdentifier("native.life.warranty.starts")
                Toggle(isOn: $hasEnd) { Text.shell("Has an end date") }
                    .accessibilityIdentifier("native.life.warranty.hasEnd")
                if hasEnd {
                    DatePicker(selection: $expires, displayedComponents: .date) { Text.shell("Last covered day") }
                        .accessibilityIdentifier("native.life.warranty.expires")
                }
                TextField(text: $conditions, axis: .vertical) {
                    Text.shell("Stated terms").foregroundStyle(Lumen.secondaryInk)
                }
                .accessibilityIdentifier("native.life.warranty.conditions")
                if hasEnd, item.lastDay == nil {
                    Toggle(isOn: $remind) { Text.shell("Remind me") }
                        .accessibilityIdentifier("native.life.warranty.remind")
                    if remind {
                        Stepper(value: $days, in: 0...365) {
                            Text.shell("Reminder \(days) days before the end")
                        }
                    }
                }
            }
        }

        func fill() {
            guard let warranty = item.warranty else {
                starts =
                    item.acquired.flatMap(NativeFinancialDay.display)
                    ?? ledger.financialDay(referenceDate).flatMap(NativeFinancialDay.display) ?? starts
                expires = Calendar(identifier: .gregorian).date(byAdding: .year, value: 1, to: starts) ?? starts
                return
            }
            starts = NativeFinancialDay.display(warranty.starts) ?? starts
            hasEnd = warranty.expires != nil
            expires = warranty.expires.flatMap(NativeFinancialDay.display) ?? starts
            conditions = warranty.conditions
            remind = warranty.reminderDaysBefore != nil
            days = warranty.reminderDaysBefore ?? days
        }

        func save() async {
            guard let first = NativeFinancialDay.from(starts), let last = NativeFinancialDay.from(expires) else {
                return
            }
            guard !hasEnd || last >= first else {
                error = "The end must be after the start."
                return
            }
            guard let stated = DomainText.label(conditions, maximumLength: 1000) else {
                error = "Enter the stated terms."
                return
            }
            let reminder = hasEnd && remind ? days : nil
            if reminder != nil, item.lastDay == nil, !(await session.requestReminderPermission()) {
                error = "Allow notifications in Settings, or turn off the reminder."
                return
            }
            let saved = await session.update { book in
                guard let index = book.ownedItems.firstIndex(where: { $0.id == item.id }) else { return }
                book.ownedItems[index].warranty = .init(
                    id: item.warranty?.id ?? .init(), starts: first, expires: hasEnd ? last : nil, conditions: stated,
                    reminderDaysBefore: reminder)
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }

    struct NativeOwnedPurchasePicker: View {
        let session: NativeLifeSession
        let item: NativeOwnedItem
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeOverviewReferenceDate) var referenceDate

        var body: some View {
            NativeLifeSourcePicker(
                title: "Link purchase", empty: "No purchase records yet.", sources: sources
            ) { source in
                await session.update {
                    $0.setPurchase(.init(event: source.event.id, component: source.component.id), itemID: item.id)
                }
            }
        }

        private var sources: [NativeSourceRecords.Source] {
            guard let book = ledger.book, let today = ledger.financialDay(referenceDate) else { return [] }
            return NativeOwnedItems.purchaseSources(in: book, today: today)
        }
    }
#endif
