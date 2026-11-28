#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRecordBatchEditSheet: View {
        let selected: [EntityID<LedgerEvent>]
        let onAccepted: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var overview
        @Environment(\.dismiss) private var dismiss
        @State private var addedTags: Set<ScopedReference<VeyrandiCore.Tag>> = []

        var body: some View {
            NavigationStack {
                LumenList {
                    listContent
                }
                .navigationTitle(Text.shell("Edit"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                }
            }
        }

        @ViewBuilder private var listContent: some View {
            NavigationLink {
                categories
            } label: {
                Label {
                    Text.shell("Change category")
                } icon: {
                    Image(systemName: "tag")
                }
            }
            .accessibilityIdentifier("native.record.batch.category")
            NavigationLink {
                tags
            } label: {
                Label {
                    Text.shell("Tags")
                } icon: {
                    Image(systemName: "number")
                }
            }
            .accessibilityIdentifier("native.record.batch.tags")
            if overview?.value?.trips.isEmpty == false {
                NavigationLink {
                    trips
                } label: {
                    Label {
                        Text.shell("Trip or event")
                    } icon: {
                        Image(systemName: "flag")
                    }
                }
                .accessibilityIdentifier("native.record.batch.trip")
            }
            NavigationLink {
                accounts
            } label: {
                Label {
                    Text.shell("Account")
                } icon: {
                    Image(systemName: "creditcard")
                }
            }
            .accessibilityIdentifier("native.record.batch.account")

        }

        private func review(_ change: NativeRecordEditChange) -> some View {
            NativeRecordBatchReview(selected: selected, change: change) {
                dismiss()
                onAccepted()
            }
        }

        private var categories: some View {
            LumenList {
                NavigationLink {
                    review(.category(nil))
                } label: {
                    Text.shell("Uncategorized")
                }
                ForEach(batchCategories, id: \.id) { value in
                    NavigationLink {
                        review(.category(.init(spaceID: value.metadata.spaceID, id: value.id)))
                    } label: {
                        Text(verbatim: value.name)
                    }
                    .accessibilityIdentifier("native.record.batch.category.\(value.name)")
                }
            }
            .navigationTitle(Text.shell("Change category"))
        }

        private var batchCategories: [VeyrandiCore.Category] {
            ledger.book?.catalog.categories.filter { $0.metadata.state.isActive } ?? []
        }

        private var tags: some View {
            LumenList {
                Section {
                    ForEach(ledger.book?.catalog.tags.filter { $0.metadata.state.isActive } ?? [], id: \.id) { tag in
                        let reference = ScopedReference<VeyrandiCore.Tag>(spaceID: tag.metadata.spaceID, id: tag.id)
                        Toggle(
                            isOn: Binding(
                                get: { addedTags.contains(reference) },
                                set: { isOn in
                                    if isOn { addedTags.insert(reference) } else { addedTags.remove(reference) }
                                })
                        ) {
                            Text(verbatim: tag.name)
                        }
                        .accessibilityIdentifier("native.record.batch.tag.\(tag.name)")
                    }
                } footer: {
                    Text.shell("Choose the tags to add to every selected record.")
                }
                NavigationLink {
                    review(.addTags(addedTags))
                } label: {
                    Text.shell("Review changes")
                }
                .disabled(addedTags.isEmpty)
                .accessibilityIdentifier("native.record.batch.tags.review")
            }
            .navigationTitle(Text.shell("Tags"))
        }

        private var trips: some View {
            LumenList {
                NavigationLink {
                    NativeRecordBatchTripReview(selected: selected, trip: nil) {
                        dismiss()
                        onAccepted()
                    }
                } label: {
                    Text.shell("None")
                }
                ForEach((overview?.value?.trips ?? []).filter { !$0.isClosed }, id: \.id) { trip in
                    NavigationLink {
                        NativeRecordBatchTripReview(selected: selected, trip: trip) {
                            dismiss()
                            onAccepted()
                        }
                    } label: {
                        Text(verbatim: trip.definition.name)
                    }
                }
            }
            .navigationTitle(Text.shell("Trip or event"))
        }

        private var accounts: some View {
            LumenList {
                ForEach(ledger.book?.units.filter { $0.metadata.state.isActive } ?? [], id: \.id) { unit in
                    NavigationLink {
                        review(.account(.init(spaceID: unit.metadata.spaceID, id: unit.id)))
                    } label: {
                        NativeAccountUnitName(unit: unit)
                    }
                    .accessibilityIdentifier("native.record.batch.account.\(unit.id.rawValue.uuidString)")
                }
            }
            .navigationTitle(Text.shell("Account"))
        }
    }

    private struct NativeAccountUnitName: View {
        let unit: AccountUnit
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if let name { Text(verbatim: name) }
        }

        private var name: String? {
            guard let book = ledger.book else { return nil }
            do {
                return try NativeAccountUnitLabel.text(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale)
            } catch {
                NativeFailureLog.record("batch edit account label", error)
                return nil
            }
        }
    }

    private struct NativeRecordBatchReview: View {
        let selected: [EntityID<LedgerEvent>]
        let change: NativeRecordEditChange
        let onAccepted: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var commit = NativeRecordCommit()
        @State private var plan: NativeRecordEditPlan?
        @State private var failed = false

        var body: some View {
            LumenList {
                NativeRecordCommitFailure(commit: commit) {
                    Task { if await commit.retry(ledger: ledger) { onAccepted() } }
                }
                if failed || commit.rejected {
                    Text.shell("The records changed. Close this review and check the current records.")
                }
                if let plan {
                    NativeRecordBatchPlanContent(plan: plan, book: ledger.book)
                    Button {
                        apply()
                    } label: {
                        Text.shell("Apply")
                    }
                    .disabled(plan.command == nil || commit.locked)
                    .accessibilityIdentifier("native.record.batch.apply")
                }
            }
            .navigationTitle(Text.shell("Review changes"))
            .navigationBarBackButtonHidden(commit.locked)
            .interactiveDismissDisabled(commit.locked)
            .onDisappear { Task { await commit.release(ledger: ledger) } }
            .task { if plan == nil { prepare() } }
        }

        private func prepare() {
            guard let read = ledger.financialRead else { failed = true; return }
            do {
                plan = try NativeRecordEdit.prepare(
                    change, records: selected.map { .init(spaceID: read.ledger.spaceID, id: $0) }, book: read.ledger,
                    deviceID: ledger.deviceID, operationID: UUID(), at: Date())
            } catch { failed = true }
        }

        private func apply() {
            let change = change
            let selected = selected
            let device = ledger.deviceID
            let shown = Set((self.plan?.changed ?? []).map(\.id))
            Task {
                let accepted = await commit.submit(ledger: ledger) { read, instant, id in
                    let plan = try NativeRecordEdit.prepare(
                        change, records: selected.map { .init(spaceID: read.ledger.spaceID, id: $0) },
                        book: read.ledger, deviceID: device, operationID: id, at: instant)
                    guard Set(plan.changed.map(\.id)) == shown else { throw DomainValidationError.conflict }
                    guard let command = plan.command else { throw DomainValidationError.conflict }
                    return command
                }
                if accepted { onAccepted() }
            }
        }
    }

    private struct NativeRecordBatchPlanContent: View {
        let plan: NativeRecordEditPlan
        let book: LedgerBook?

        var body: some View {
            if !plan.changed.isEmpty {
                Section {
                    ForEach(plan.changed, id: \.id) { NativeTransactionRow(event: $0) }
                } header: {
                    Text.shell("\(plan.changed.count) will change")
                }
                .accessibilityIdentifier("native.record.batch.changed")
            }
            if !plan.skipped.isEmpty {
                Section {
                    ForEach(skippedRecords, id: \.event.id) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            NativeTransactionRow(event: item.event)
                            Text.shell(item.reason.reasonKey).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                } header: {
                    Text.shell("\(plan.skipped.count) will stay")
                }
                .accessibilityIdentifier("native.record.batch.skipped")
            }
        }

        private var skippedRecords: [(event: LedgerEvent, reason: NativeRecordEditSkip)] {
            (book?.events ?? []).compactMap { event in plan.skipped[event.id].map { (event, $0) } }
        }
    }

    extension NativeRecordEditSkip {
        fileprivate var reasonKey: LocalizedStringKey {
            switch self {
            case .transfer: "Part of a transfer"
            case .fixedPurpose: "This record keeps its purpose"
            case .typeMismatch: "The type does not fit"
            case .split: "Undo the split first"
            case .currency: "The currency does not fit"
            case .alreadySet: "Already has this value"
            }
        }
    }

    private struct NativeRecordBatchTripReview: View {
        let selected: [EntityID<LedgerEvent>]
        let trip: NativeOverviewTrip?
        let onAccepted: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var overview
        @State private var failed = false
        @State private var saving = false

        var body: some View {
            LumenList {
                if failed {
                    Section {
                        Text.shell("Could not save").fontWeight(.semibold)
                        Text.shell("Nothing was changed.")
                    }
                }
                Section {
                    ForEach(records, id: \.id) { NativeTransactionRow(event: $0) }
                } header: {
                    Text.shell("\(records.count) will change")
                }
                Button {
                    apply()
                } label: {
                    Text.shell(failed ? "Retry" : "Apply")
                }
                .disabled(saving || records.isEmpty)
                .accessibilityIdentifier("native.record.batch.applyTrip")
            }
            .navigationTitle(Text.shell("Review changes"))
        }

        private var records: [LedgerEvent] {
            let ids = Set(selected)
            let closed = overview?.recordsInClosedTrips ?? []
            return ledger.book?.events.filter {
                ids.contains($0.id) && $0.metadata.state.isActive && !closed.contains($0.id.rawValue)
            } ?? []
        }

        private func apply() {
            guard let overview, let read = ledger.financialRead else {
                failed = true
                return
            }
            saving = true
            Task {
                defer { saving = false }
                let accepted = await overview.assign(records: Set(selected.map(\.rawValue)), to: trip?.id, read: read)
                failed = !accepted
                if accepted { onAccepted() }
            }
        }
    }
#endif
