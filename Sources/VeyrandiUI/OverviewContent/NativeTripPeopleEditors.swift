#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeTripMembersEditor: View {
        let tripID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        private var trip: NativeOverviewTrip? { content?.value?.trips.first { $0.id == tripID } }
        @State private var name = ""
        @State private var failed = false

        private var sharing: NativeTripSharing { trip?.extras.sharing ?? .none }
        private var members: [String] { sharing.members }

        var body: some View {
            LumenList {
                Section {
                    if members.isEmpty { Text.shell("Only you") }
                    ForEach(Array(members.enumerated()), id: \.offset) { index, member in
                        Text(verbatim: member)
                            .deleteDisabled(index == 0 || isUsed(index))
                    }
                    .onDelete { offsets in Task { await remove(offsets) } }
                }
                Section {
                    TextField(text: $name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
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
            do {
                _ = await save(try sharing.removingMembers(at: offsets))
            } catch {
                NativeFailureLog.record("overview trip member removal", error)
            }
        }

        private func save(members next: [String], payers: [UUID: Int]) async -> Bool {
            do {
                return await save(
                    try NativeTripSharing(members: next, payers: payers, settlements: sharing.settlements))
            } catch {
                failed = true
                return false
            }
        }

        private func save(_ shared: NativeTripSharing) async -> Bool {
            guard let trip else { failed = true; return false }
            let extras = NativeTripExtras(
                travelCurrency: trip.extras.travelCurrency, sharing: shared, categoryPlan: trip.extras.categoryPlan)
            let writer = NativeTripExtrasWriter(content: content, read: ledger.financialRead)
            failed = await !writer.save(trip, extras: extras)
            return !failed
        }
    }

    struct NativeTripPayersEditor: View {
        let tripID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        private var trip: NativeOverviewTrip? { content?.value?.trips.first { $0.id == tripID } }
        @State private var failed = false

        private var records: [LedgerEvent] {
            guard let trip else { return [] }
            return ledger.book?.events.filter {
                trip.linkedEventIDs.contains($0.id.rawValue) && $0.metadata.state.hasFinancialEffect
            } ?? []
        }

        var body: some View {
            LumenList {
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
                    let next: NativeTripSharing
                    do {
                        next = try NativeTripSharing(
                            members: sharing.members, payers: payers, settlements: sharing.settlements)
                    } catch {
                        NativeFailureLog.record("overview trip payer change", error)
                        failed = true
                        return
                    }
                    let extras = NativeTripExtras(
                        travelCurrency: trip.extras.travelCurrency, sharing: next,
                        categoryPlan: trip.extras.categoryPlan)
                    Task {
                        failed = await !NativeTripExtrasWriter(content: content, read: ledger.financialRead)
                            .save(trip, extras: extras)
                    }
                })
        }
    }
#endif
