#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOwnedItemPage: View {
        let root: RootDestination
        let itemID: EntityID<OwnedItem>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @State private var sheet: NativeOwnedSheet?
        @State private var retry: NativeLifeRetry?

        private var item: NativeOwnedItem? { life?.book?.ownedItems.first { $0.id == itemID } }
        private var saving: Bool { life?.isSaving ?? true }
        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }

        var body: some View {
            LumenList {
                if let item, let today {
                    detailsSection(item)
                    purchaseSection(item, today: today)
                    warrantySection(item, today: today)
                    actionsSection(item)
                } else {
                    Text.shell("This record is no longer available.")
                }
            }
            .navigationTitle(Text(verbatim: item?.name ?? ""))
            .accessibilityIdentifier("native.life.item")
            .sheet(item: $sheet) { kind in
                if let life, let item {
                    switch kind {
                    case .edit: NativeOwnedItemForm(session: life, existing: item)
                    case .warranty: NativeWarrantyForm(session: life, item: item)
                    case .purchase: NativeOwnedPurchasePicker(session: life, item: item)
                    }
                }
            }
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
                        Text(verbatim: NativeLifeFormat.day(acquired)).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Acquired")
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }

        private func purchaseSection(_ item: NativeOwnedItem, today: FinancialDate) -> some View {
            let amount = ledger.book.flatMap { NativeOwnedItems.purchaseAmount(item, ledger: $0) }
            let job = item.hoursJob.flatMap { id in life?.book?.jobs.first { $0.id == id } }
            return Section {
                if let link = item.purchase {
                    NativeLifeMoneyRow(
                        title: "Purchase", value: amount, missing: "The linked record is no longer active.",
                        identifier: "native.life.item.purchase")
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
                        Text.shell("Unlink").frame(minHeight: 44)
                    }
                    .disabled(saving)
                    .accessibilityIdentifier("native.life.item.purchase.unlink")
                } else {
                    Text.shell("No proof of purchase.")
                    Button {
                        sheet = .purchase
                    } label: {
                        Text.shell("Link purchase").frame(minHeight: 44)
                    }
                    .disabled(ledger.book == nil)
                    .accessibilityIdentifier("native.life.item.purchase.add").nativeWriteControl()
                }
                if let amount, let job {
                    NativeWorkHoursRow(price: amount, job: job, day: today)
                }
            } header: {
                Text.shell("Proof of purchase")
            }
        }

        private func warrantySection(_ item: NativeOwnedItem, today: FinancialDate) -> some View {
            let summary = ledger.financialRead.flatMap { read -> WarrantyDateSummary? in
                do {
                    return try NativeOwnedItems.warrantySummary(item, read: read, cutoff: today)
                } catch {
                    NativeFailureLog.record("Warranty summary", error)
                    return nil
                }
            }
            return Section {
                if let warranty = item.warranty {
                    NativeWarrantyStatusText(summary: summary)
                    warrantyDetails(warranty)
                } else {
                    Text.shell("Warranty terms are not stated.")
                        .accessibilityIdentifier("native.life.item.warranty.status")
                }
                Button {
                    sheet = .warranty
                } label: {
                    Text.shell(item.warranty == nil ? "Add warranty terms" : "Edit warranty terms")
                        .frame(minHeight: 44)
                }
                .accessibilityIdentifier("native.life.item.warranty.edit").nativeWriteControl()
            } header: {
                Text.shell("Warranty")
            } footer: {
                Text.shell("Dates you stated. They are not legal coverage or a claim.")
            }
        }

        @ViewBuilder
        private func warrantyDetails(_ warranty: NativeWarranty) -> some View {
            LabeledContent {
                Text(verbatim: NativeLifeFormat.day(warranty.starts)).foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell("Starts")
            }
            .accessibilityElement(children: .combine)
            if let expires = warranty.expires {
                LabeledContent {
                    Text(verbatim: NativeLifeFormat.day(expires)).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Last covered day")
                }
                .accessibilityElement(children: .combine)
            }
            Text(verbatim: warranty.conditions)
            if let days = warranty.reminderDaysBefore {
                Text.shell("Reminder \(days) days before the end")
                    .accessibilityIdentifier("native.life.item.warranty.reminder")
            }
        }

        private func actionsSection(_ item: NativeOwnedItem) -> some View {
            Section {
                Button {
                    sheet = .edit
                } label: {
                    Text.shell("Edit item").frame(minHeight: 44)
                }
                .accessibilityIdentifier("native.life.item.edit").nativeWriteControl()
                Button {
                    Task {
                        retry = await life?.write { book in
                            guard let index = book.ownedItems.firstIndex(where: { $0.id == itemID }) else { return }
                            book.ownedItems[index].archived.toggle()
                        }
                    }
                } label: {
                    Text.shell(item.archived ? "Restore" : "Archive").frame(minHeight: 44)
                }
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
        fileprivate mutating func setPurchase(_ link: NativeLifeRecordLink?, itemID: EntityID<OwnedItem>) {
            guard let index = ownedItems.firstIndex(where: { $0.id == itemID }) else { return }
            ownedItems[index].purchase = link
        }
    }

    struct NativeOwnedItemForm: View {
        let session: NativeLifeSession
        let existing: NativeOwnedItem?
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var name = ""
        @State private var quantity = ""
        @State private var hasAcquired = false
        @State private var acquired = Date()
        @State private var job: EntityID<Job>?
        @State private var error: LocalizedStringKey?

        var body: some View {
            NativeLifeFormFrame(
                title: existing == nil ? "New owned item" : "Edit item", session: session, error: error,
                identifier: "native.life.item.save", save: save
            ) {
                TextField(text: $name) { Text.shell("Item name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.life.item.name")
                TextField(text: $quantity) { Text.shell("Quantity").foregroundStyle(Lumen.secondaryInk) }
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("native.life.item.quantity")
                Toggle(isOn: $hasAcquired) { Text.shell("Has an acquired date") }
                if hasAcquired {
                    DatePicker(selection: $acquired, displayedComponents: .date) { Text.shell("Acquired") }
                }
                Picker(selection: $job) {
                    Text.shell("None").tag(EntityID<Job>?.none)
                    ForEach(session.book?.jobs ?? []) { Text(verbatim: $0.name).tag(Optional($0.id)) }
                } label: {
                    Text.shell("Job for hours")
                }
                .accessibilityIdentifier("native.life.item.job")
            }
            .onAppear(perform: fill)
        }

        private func fill() {
            guard let existing else { return }
            name = existing.name
            quantity = NativeLifeFormat.decimal(existing.quantity, locale: locale)
            hasAcquired = existing.acquired != nil
            acquired = existing.acquired.flatMap(NativeFinancialDay.display) ?? acquired
            job = existing.hoursJob
        }

        private func save() async {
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
            let saved = await session.update { book in
                if let existing, let index = book.ownedItems.firstIndex(where: { $0.id == existing.id }) {
                    book.ownedItems[index].name = valid
                    book.ownedItems[index].quantity = count
                    book.ownedItems[index].acquired = day
                    book.ownedItems[index].hoursJob = job
                } else {
                    book.ownedItems.append(
                        .init(name: valid, quantity: count, acquired: day, hoursJob: job, createdAt: Date()))
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }

    struct NativeWarrantyForm: View {
        let session: NativeLifeSession
        let item: NativeOwnedItem
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @State private var starts = Date()
        @State private var hasEnd = true
        @State private var expires = Date()
        @State private var conditions = ""
        @State private var remind = false
        @State private var days = 30
        @State private var error: LocalizedStringKey?

        var body: some View {
            NativeLifeFormFrame(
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
                if hasEnd {
                    Toggle(isOn: $remind) { Text.shell("Remind me") }
                        .accessibilityIdentifier("native.life.warranty.remind")
                    if remind {
                        Stepper(value: $days, in: 0...365) {
                            Text.shell("Reminder \(days) days before the end")
                        }
                    }
                }
            }
            .onAppear(perform: fill)
        }

        private func fill() {
            guard let warranty = item.warranty else {
                starts =
                    item.acquired.flatMap(NativeFinancialDay.display)
                    ?? NativeFinancialDay.current(referenceDate).flatMap(NativeFinancialDay.display) ?? starts
                expires = Calendar.current.date(byAdding: .year, value: 1, to: starts) ?? starts
                return
            }
            starts = NativeFinancialDay.display(warranty.starts) ?? starts
            hasEnd = warranty.expires != nil
            expires = warranty.expires.flatMap(NativeFinancialDay.display) ?? starts
            conditions = warranty.conditions
            remind = warranty.reminderDaysBefore != nil
            days = warranty.reminderDaysBefore ?? days
        }

        private func save() async {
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
            if reminder != nil, !(await session.requestReminderPermission()) {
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
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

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
            guard let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) else { return [] }
            return NativeOwnedItems.purchaseSources(in: book, today: today)
        }
    }
#endif
