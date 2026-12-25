#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRecordLocationRow: View {
        let event: LedgerEvent
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(\.amountsHidden) private var hidden
        @State private var open = false

        private var name: String? {
            guard let reference = event.content.annotations.place else { return nil }
            return ledger.book?.catalog.places.first { $0.id == reference.id }?.name
        }

        var body: some View {
            if NativeRecordPlace.canEdit(event), sharing?.access?.canWrite != false {
                NativeRecordFieldRow(
                    title: "Location", value: name.map { NativeNameMask.name($0, hidden: hidden) },
                    placeholder: "Add location",
                    identifier: "native.transaction.location"
                ) { open = true }
                .sheet(isPresented: $open) { NativeRecordLocationSheet(event: event, currentName: name ?? "") }
            } else if let name {
                LabeledContent {
                    Text(verbatim: NativeNameMask.name(name, hidden: hidden)).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Location")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.transaction.location")
            }
        }
    }

    struct NativeRecordLocationSheet: View {
        let event: LedgerEvent
        let currentName: String
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var commit = NativeRecordCommit()

        var body: some View {
            NavigationStack {
                NativeLocationLevel(
                    name: currentName, saved: event.content.annotations.place,
                    removable: event.content.annotations.place != nil, locked: commit.locked,
                    inputChanged: { commit.inputChanged() }, save: store,
                    status: {
                        NativeRecordCommitFailure(commit: commit) {
                            Task { await finish(commit.retry(ledger: ledger)) }
                        }
                        if commit.rejected {
                            Text.shell("The records changed. Close this review and check the current records.")
                        }
                    })
            }
            .interactiveDismissDisabled(commit.locked)
            .onDisappear { Task { await commit.release(ledger: ledger) } }
        }

        private func store(_ choice: NativeRecordPlaceChoice) async {
            await finish(
                commit.submit(ledger: ledger) { read, instant, id in
                    try NativeRecordPlace.prepare(
                        name: choice.name, saved: choice.saved, result: choice.result,
                        record: .init(spaceID: read.ledger.spaceID, id: event.id), book: read.ledger,
                        deviceID: ledger.deviceID, operationID: id, at: instant)
                })
        }

        private func finish(_ accepted: Bool) {
            if accepted { dismiss() }
        }
    }
#endif
