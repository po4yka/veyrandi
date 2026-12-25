#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRecordBatchTripReview: View {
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
                        Text.shell("Could not save").fontWeight(.medium)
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
                .buttonStyle(.actionCapsule)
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
