#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOwnedItemPage: View {
        let root: RootDestination
        let itemID: EntityID<OwnedItem>
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeLifeSession) var life
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var sheet: NativeOwnedSheet?
        @State private var retry: NativeLifeRetry?
        @State private var removal: NativeAttachmentRemoval?

        var item: NativeOwnedItem? { life?.book?.ownedItems.first { $0.id == itemID } }
        private var saving: Bool { life?.isSaving ?? true }
        var today: FinancialDate? { ledger.financialDay(referenceDate) }

        var body: some View {
            LumenList {
                if let item, let today {
                    NativeOwnedItemTimeSection(item: item, today: today) { sheet = .edit }
                    detailsSection(item)
                    purchaseSection(item, today: today)
                    warrantySection(item, today: today)
                    NativeTransactionAttachments(owner: .ownedItem(itemID), now: ledger.now) { removal = $0 }
                    actionsSection(item)
                } else {
                    Text.shell("This record is no longer available.")
                }
            }
            .navigationTitle(Text(verbatim: NativeNameMask.name(item?.name ?? "", hidden: hidden)))
            .accessibilityIdentifier("native.life.item")
            .sheet(item: $sheet) { kind in
                if let life, let item {
                    switch kind {
                    case .edit:
                        NativeOwnedItemForm(
                            session: life, existing: item, now: ledger.instant(referenceDate))
                    case .warranty: NativeWarrantyForm(session: life, item: item, now: ledger.now())
                    case .purchase: NativeOwnedPurchasePicker(session: life, item: item)
                    }
                }
            }
            .nativeAttachmentRemovalQuestion($removal, note: "The item does not change.")
            .nativeLifeWriteFailure($retry, session: life)
        }

        private func detailsSection(_ item: NativeOwnedItem) -> some View {
            Section {
                LabeledContent {
                    Text(verbatim: NativeLifeFormat.decimal(item.quantity, locale: locale)).monospacedDigit()
                        .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Quantity")
                }
                .accessibilityElement(children: .combine)
                if let acquired = item.acquired {
                    LabeledContent {
                        Text(verbatim: NativePlanText.day(acquired, locale: locale)).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Acquired")
                    }
                    .accessibilityElement(children: .combine)
                }
                if let last = item.lastDay {
                    LabeledContent {
                        Text(verbatim: NativePlanText.day(last, locale: locale)).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Last day")
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }

        private func purchaseSection(_ item: NativeOwnedItem, today: FinancialDate) -> some View {
            let purchase = ledger.book.flatMap { NativeOwnedItems.purchase(item, ledger: $0) }
            let amount = purchase?.amount
            let job = item.hoursJob.flatMap { id in life?.book?.jobs.first { $0.id == id } }
            return Section {
                if let link = item.purchase {
                    NativeLifeMoneyRow(
                        title: "Purchase", value: amount, missing: "The linked record is no longer active.",
                        identifier: "native.life.item.purchase",
                        time: purchase.flatMap {
                            figures.text(
                                $0.amount, on: $0.day, as: .cost, estimated: figures.converts($0.amount, on: $0.day))
                        })
                    if amount != nil {
                        NavigationLink(
                            value: ShellRoute.transactionEvent(
                                root: root, spaceID: ledger.spaceID.rawValue, eventID: link.event.rawValue)
                        ) {
                            Text.shell("Open purchase record")
                        }
                        .accessibilityIdentifier("native.life.item.purchase.open")
                    }
                    Button(role: .destructive) {
                        Task { retry = await life?.write { $0.setPurchase(nil, itemID: itemID) } }
                    } label: {
                        Text.shell("Unlink")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(saving)
                    .accessibilityIdentifier("native.life.item.purchase.unlink")
                } else {
                    LumenWords("No proof of purchase.")
                    Button {
                        sheet = .purchase
                    } label: {
                        Text.shell("Link purchase")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(ledger.book == nil)
                    .accessibilityIdentifier("native.life.item.purchase.add").nativeWriteControl()
                }
                if let amount, let job {
                    NativeWorkHoursRow(price: amount, job: job, day: today)
                }
            } header: {
                LumenWords("Proof of purchase")
            }
        }

        private func warrantySection(_ item: NativeOwnedItem, today: FinancialDate) -> some View {
            let summary = ledger.financialRead.flatMap {
                NativeOwnedItems.warrantySummaryIfAvailable(item, read: $0, cutoff: today)
            }
            return Section {
                if let warranty = item.warranty {
                    NativeWarrantyStatusText(summary: summary)
                    warrantyDetails(warranty, reminds: item.lastDay == nil)
                } else {
                    Text.shell("Warranty terms are not stated.")
                        .accessibilityIdentifier("native.life.item.warranty.status")
                }
                Button {
                    sheet = .warranty
                } label: {
                    Text.shell(item.warranty == nil ? "Add warranty terms" : "Edit warranty terms")

                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.life.item.warranty.edit").nativeWriteControl()
            } header: {
                Text.shell("Warranty")
            } footer: {
                Text.shell("Dates you stated. They are not legal coverage or a claim.")
            }
        }

        @ViewBuilder
        private func warrantyDetails(_ warranty: NativeWarranty, reminds: Bool) -> some View {
            LabeledContent {
                Text(verbatim: NativePlanText.day(warranty.starts, locale: locale)).foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell("Starts")
            }
            .accessibilityElement(children: .combine)
            if let expires = warranty.expires {
                LabeledContent {
                    Text(verbatim: NativePlanText.day(expires, locale: locale)).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Last covered day")
                }
                .accessibilityElement(children: .combine)
            }
            LumenWords(verbatim: warranty.conditions)
            if reminds, let days = warranty.reminderDaysBefore {
                Text.shell("Reminder \(days) days before the end")
                    .accessibilityIdentifier("native.life.item.warranty.reminder")
            }
        }

        private func actionsSection(_ item: NativeOwnedItem) -> some View {
            Section {
                Button {
                    sheet = .edit
                } label: {
                    Text.shell("Edit owned item")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.life.item.edit").nativeWriteControl()
                Button {
                    Task {
                        retry = await life?.write { book in
                            guard let index = book.ownedItems.firstIndex(where: { $0.id == itemID }) else { return }
                            book.ownedItems[index].archived.toggle()
                        }
                    }
                } label: {
                    LumenWords(item.archived ? "Restore" : "Archive")
                }
                .buttonStyle(.actionCapsule)
                .disabled(saving)
                .accessibilityIdentifier("native.life.item.archive").nativeWriteControl()
            }
        }
    }

    struct NativeWarrantyStatusText: View {
        let summary: WarrantyDateSummary?

        var body: some View {
            Group {
                switch summary?.status {
                case .inDateRange:
                    if summary?.daysRemaining == 0 {
                        Text.shell("Last day today")
                    } else {
                        Text.shell("\(summary?.daysRemaining ?? 0) days left")
                    }
                case .expired: Text.shell("Expired")
                case .notStarted: Text.shell("Not started")
                case .openEnded: Text.shell("No end date")
                case .inactive, nil: Text.shell("Unavailable")
                }
            }
            .accessibilityIdentifier("native.life.item.warranty.status")
        }
    }

    enum NativeOwnedSheet: String, Identifiable {
        case edit, warranty, purchase
        var id: String { rawValue }
    }

    extension NativeLifeBook {
        mutating func setPurchase(_ link: NativeLifeRecordLink?, itemID: EntityID<OwnedItem>) {
            guard let index = ownedItems.firstIndex(where: { $0.id == itemID }) else { return }
            ownedItems[index].purchase = link
        }
    }

    struct NativeOwnedItemForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        let session: NativeLifeSession
        let existing: NativeOwnedItem?
        private let now: Date
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var name = ""
        @State private var quantity = ""
        @State private var hasAcquired = false
        @State var acquired: Date
        @State private var hasEnded = false
        @State private var last: Date
        @State private var job: EntityID<Job>?
        @State var error: String.LocalizationValue?

        init(session: NativeLifeSession, existing: NativeOwnedItem?, now: Date) {
            self.session = session
            self.existing = existing
            self.now = now
            _acquired = State(initialValue: now)
            _last = State(initialValue: now)
        }

        private var first: Date { hasAcquired ? min(acquired, now) : .distantPast }

        private func draftValues() -> [AnyHashable] {
            [name, quantity, hasAcquired, acquired, hasEnded, last, job as AnyHashable]
        }

        var body: some View {
            NativeLifeFormFrame(
                draft: draftValues, prepare: fill,
                title: existing == nil ? "New owned item" : "Edit owned item", session: session, error: error,
                identifier: "native.life.item.save", save: save
            ) {
                TextField(text: $name) { Text.shell("Item name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.life.item.name")
                TextField(text: $quantity) { Text.shell("Quantity").foregroundStyle(Lumen.secondaryInk) }
                    .fieldKeyboard(.decimalPad)
                    .accessibilityIdentifier("native.life.item.quantity")
                Toggle(isOn: $hasAcquired) { Text.shell("Has an acquisition date") }
                if hasAcquired {
                    DatePicker(selection: $acquired, displayedComponents: .date) { Text.shell("Acquired") }
                }
                if existing != nil {
                    Toggle(isOn: $hasEnded) { Text.shell("I no longer have it") }
                        .accessibilityIdentifier("native.life.item.ended")
                }
                if hasEnded {
                    let ending = Binding {
                        max(last, first)
                    } set: {
                        last = $0
                    }
                    DatePicker(selection: ending, in: first...now, displayedComponents: .date) {
                        Text.shell("Last day")
                    }
                    .accessibilityIdentifier("native.life.item.lastDay")
                }
                LumenPicker(selection: $job) {
                    Text.shell("None").tag(EntityID<Job>?.none)
                    ForEach(session.book?.jobs ?? []) {
                        Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                    }
                } label: {
                    Text.shell("Job for work time")
                }
                .accessibilityIdentifier("native.life.item.job")
            }
        }

        func fill() {
            guard let existing else { return }
            name = existing.name
            quantity = NativeLifeFormat.decimal(existing.quantity, locale: locale)
            hasAcquired = existing.acquired != nil
            acquired = existing.acquired.flatMap(NativeFinancialDay.display) ?? acquired
            hasEnded = existing.lastDay != nil
            last = existing.lastDay.flatMap(NativeFinancialDay.display) ?? last
            job = existing.hoursJob
        }

        func save() async {
            guard let valid = NativeLifeFormat.name(name) else {
                error = "Enter a name of up to 80 characters."
                return
            }
            guard let count = NativeLifeFormat.parseDecimal(quantity, locale: locale, empty: .one), count.isPositive
            else {
                error = "Enter a quantity of more than zero."
                return
            }
            let day = hasAcquired ? NativeFinancialDay.from(acquired) : nil
            let end = hasEnded ? NativeFinancialDay.from(max(last, first)) : nil
            if let day, let end, end < day {
                error = "The last day is before the purchase date."
                return
            }
            if var item = existing, let book = ledger.book {
                item.acquired = day
                item.lastDay = end
                if NativeOwnedItems.endsBeforePurchase(item, ledger: book) {
                    error = "The last day is before the purchase date."
                    return
                }
            }
            let saved = await session.update { book in
                if let existing, let index = book.ownedItems.firstIndex(where: { $0.id == existing.id }) {
                    book.ownedItems[index].name = valid
                    book.ownedItems[index].quantity = count
                    book.ownedItems[index].acquired = day
                    book.ownedItems[index].lastDay = end
                    book.ownedItems[index].hoursJob = job
                } else {
                    book.ownedItems.append(
                        .init(
                            name: valid, quantity: count, acquired: day, lastDay: end, hoursJob: job,
                            createdAt: ledger.now()))
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }
#endif
