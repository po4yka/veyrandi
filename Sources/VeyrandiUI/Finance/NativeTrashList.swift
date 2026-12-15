#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore

    struct NativeTrashSnapshots: View {
        let values: [CapitalSnapshot]

        var body: some View {
            ForEach(values, id: \.id) { NativeCapitalSnapshotRow(snapshot: $0, stale: false) }
        }
    }

    struct NativeTrashList: View {
        enum NavigationContext { case root, settings }
        let spaceID: UUID
        let context: NavigationContext
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell

        var body: some View {
            LumenList {
                if ledger.spaceID.rawValue == spaceID, let book = ledger.book {
                    if book.trash.isEmpty {
                        Text.shell("Trash is empty")
                    }
                    ForEach(book.trash, id: \.group.id) { entry in
                        groupLink(entry)
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("native.trash.group.\(entry.group.id.rawValue.uuidString)")
                    }
                } else {
                    Text.shell("This record is no longer available.")
                }
            }
            .navigationTitle(Text.shell("Trash"))
        }
        @ViewBuilder private func groupLink(_ entry: LedgerTrashEntry) -> some View {
            switch context {
            case .settings:
                NavigationLink {
                    NativeTrashDetail(spaceID: spaceID, groupID: entry.group.id.rawValue)
                } label: {
                    groupRow(entry)
                }
            case .root:
                Button {
                    shell.open(.trashedRecord(root: .transactions, spaceID: spaceID, groupID: entry.group.id.rawValue))
                } label: {
                    groupRow(entry)
                }
            }
        }
        private func groupRow(_ entry: LedgerTrashEntry) -> some View {
            VStack(alignment: .leading) {
                ForEach(entry.priorEvents, id: \.id) { event in NativeTransactionRow(event: event) }
                NativeTrashSnapshots(values: entry.snapshots)
            }.contentShape(Rectangle())
        }

    }

    struct NativeTrashDetail: View {
        let spaceID: UUID
        let groupID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var reviewing = false

        private var entry: LedgerTrashEntry? {
            guard ledger.spaceID.rawValue == spaceID else { return nil }
            return ledger.book?.trash.first { $0.group.id.rawValue == groupID }
        }

        var body: some View {
            LumenList {
                if let entry {
                    ForEach(entry.priorEvents, id: \.id) { event in
                        NativeTransactionRow(event: event)
                    }
                    NativeTrashSnapshots(values: entry.snapshots)
                    Button {
                        reviewing = true
                    } label: {
                        Text.shell("Restore records")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.trash.restore").nativeWriteControl()
                } else {
                    Text.shell("This record is no longer available.")
                }
            }
            .navigationTitle(Text.shell("Trash"))
            .sheet(isPresented: $reviewing) {
                NativeRecordReviewSheet(action: .restore(.init(spaceID: .init(spaceID), id: .init(groupID)))) {
                    reviewing = false
                    dismiss()
                }
            }
        }
    }
#endif
