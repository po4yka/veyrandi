#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Names of the people on a trip. The first person is you. A person who paid or settled cannot be removed.
    struct NativeTripMembersEditor: View {
        let tripID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        /// The saved trip, read again after each change so that a later edit starts from it.
        private var trip: NativeOverviewTrip? { content?.value?.trips.first { $0.id == tripID } }
        @State private var name = ""
        @State private var failed = false

        private var sharing: NativeTripSharing { trip?.extras.sharing ?? .none }
        private var members: [String] { sharing.members }

        var body: some View {
            List {
                Section {
                    if members.isEmpty { Text.shell("Only you") }
                    ForEach(Array(members.enumerated()), id: \.offset) { index, member in
                        Text(verbatim: member)
                            .deleteDisabled(index == 0 || isUsed(index))
                    }
                    .onDelete { offsets in Task { await remove(offsets) } }
                }
                Section {
                    TextField(text: $name) { Text.shell("Name") }
                        .accessibilityIdentifier("native.overview.trip.memberName")
                    Button {
                        Task { await add() }
                    } label: {
                        Text.shell("Add a person")
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || content?.isSaving != false)
                    .accessibilityIdentifier("native.overview.trip.addMember")
                }
                if failed { Text.shell("Check the name. Each person needs a different name.") }
            }
            .navigationTitle(Text.shell("People"))
        }

        private func isUsed(_ index: Int) -> Bool {
            sharing.payers.values.contains(index)
                || sharing.settlements.contains { $0.transfers.contains { $0.from == index || $0.recipient == index } }
        }

        private func add() async {
            let you = String(localized: "You", table: nil, bundle: VeyrandiTypography.localizationBundle)
            let next = (members.isEmpty ? [you] : members) + [name]
            if await save(members: next, payers: sharing.payers) { name = "" }
        }

        private func remove(_ offsets: IndexSet) async {
            guard offsets.allSatisfy({ $0 > 0 && !isUsed($0) }) else { return }
            var next = members
            next.remove(atOffsets: offsets)
            // Later people move up; their payer indices move with them.
            let payers = sharing.payers.mapValues { index in index - offsets.filter { $0 < index }.count }
            _ = await save(members: next.count < 2 ? [] : next, payers: next.count < 2 ? [:] : payers)
        }

        private func save(members next: [String], payers: [UUID: Int]) async -> Bool {
            guard let shared = try? NativeTripSharing(members: next, payers: payers, settlements: sharing.settlements)
            else { failed = true; return false }
            guard let trip else { failed = true; return false }
            let extras = NativeTripExtras(travelCurrency: trip.extras.travelCurrency, sharing: shared)
            let writer = NativeTripExtrasWriter(content: content, read: ledger.financialRead)
            failed = await !writer.save(trip, extras: extras)
            return !failed
        }
    }

    /// The person who paid each linked record. A record without a choice was paid by you.
    struct NativeTripPayersEditor: View {
        let tripID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        /// The saved trip, read again after each change so that a later edit starts from it.
        private var trip: NativeOverviewTrip? { content?.value?.trips.first { $0.id == tripID } }
        @State private var failed = false

        private var records: [LedgerEvent] {
            guard let trip else { return [] }
            return ledger.book?.events.filter {
                trip.linkedEventIDs.contains($0.id.rawValue) && $0.metadata.state.hasFinancialEffect
            } ?? []
        }

        var body: some View {
            List {
                ForEach(records, id: \.id) { event in
                    Picker(selection: binding(event.id.rawValue)) {
                        ForEach(Array((trip?.extras.sharing.members ?? []).enumerated()), id: \.offset) { index, name in
                            Text(verbatim: name).tag(index)
                        }
                    } label: {
                        NativeTransactionRow(event: event)
                    }
                    .accessibilityIdentifier("native.overview.trip.payer.\(event.id.rawValue.uuidString)")
                }
                if records.isEmpty { Text.shell("No linked records yet") }
                if failed { Text.shell("The change could not be saved. Try again.") }
            }
            .navigationTitle(Text.shell("Who paid"))
        }

        private func binding(_ id: UUID) -> Binding<Int> {
            Binding(
                get: { trip?.extras.sharing.payers[id] ?? 0 },
                set: { member in
                    guard let trip else { failed = true; return }
                    let sharing = trip.extras.sharing
                    var payers = sharing.payers
                    payers[id] = member == 0 ? nil : member
                    guard
                        let next = try? NativeTripSharing(
                            members: sharing.members, payers: payers, settlements: sharing.settlements)
                    else { failed = true; return }
                    let extras = NativeTripExtras(travelCurrency: trip.extras.travelCurrency, sharing: next)
                    Task {
                        failed = await !NativeTripExtrasWriter(content: content, read: ledger.financialRead)
                            .save(trip, extras: extras)
                    }
                })
        }
    }
#endif
