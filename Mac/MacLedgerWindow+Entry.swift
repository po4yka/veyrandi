import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension MacLedgerWindow {
    var editor: NativeEntrySession? { ledger.entries[windowID] }
    var hasDraft: Bool { editor != nil || !ledger.entries.retained.isEmpty }

    func recordDetail(_ selected: LedgerEvent, book: LedgerBook) -> some View {
        let row = MacTransaction(selected, book: book, names: MacJournalNames(book), locale: locale)
        return MacInspectorContent {
            Section {
                MacTransactionAmounts(row: row)
                LabeledContent("Record type", value: row.kind)
                LabeledContent("Account", value: row.account)
                if !amountsHidden && !row.category.isEmpty { LabeledContent("Category", value: row.category) }
                LabeledContent("Date") { MacFinancialDateText(day: row.date) }
                if !amountsHidden {
                    if let note = selected.content.note { LabeledContent("Note", value: note) }
                    if let reference = selected.content.annotations.place,
                        let place = book.catalog.places.first(where: { $0.id == reference.id })
                    {
                        LabeledContent("Place", value: place.name).accessibilityIdentifier("recordPlace")
                        if let address = place.address { LabeledContent("Address", value: address) }
                    }
                }
            }
            Button("Edit") { begin(.edit(selected)) }.disabled(!canEdit)
            Button("Duplicate") { begin(.duplicate(selected)) }.disabled(!canEdit)
            if selected.metadata.state.isActive && !selected.isEditableInEntryForm {
                Text(MacTransaction.formLimit(of: selected))
                    .font(Font.allo(.footnote)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("editUnavailableReason")
            }
            if selected.metadata.state.isActive {
                if let read = ledger.read {
                    MacRecordParts(event: selected, read: read, ledger: ledger, history: history)
                }
                MacAttachments(ledger: ledger, event: selected)
            }
        }.id(selected.id)
    }

    var selected: LedgerEvent? {
        guard page == .transactions, selection.count == 1, let id = selection.first else { return nil }
        return ledger.read?.ledger.event(id: id)
    }

    var entryUnits: [AccountUnit] {
        guard let book = ledger.read?.ledger else { return [] }
        return MacWindowEntries.activeUnits(in: book)
    }

    var canEdit: Bool { canEnter && editor == nil && selected?.isEditableInEntryForm == true }

    func begin(_ intent: MacWindowEntries.Intent? = nil) {
        guard canEnter else { return }
        let source = entryUnits.first { $0.id == selectedUnit } ?? entryUnits.first
        let action =
            intent ?? ledger.entries.retained.first.map(MacWindowEntries.Intent.resume) ?? .new(.expense, source)
        Task {
            if editor == nil { await ledger.entries.begin(action, in: windowID, locale: locale) }
            if editor != nil { entering = true; inspector = true }
        }
    }

    func finish(_ saved: Bool, next: NativeEntryKind?) {
        Task {
            let draft = saved ? editor?.draft : nil
            if let draft { history.register(draft, ledger: ledger, manager: undoManager) }
            await ledger.entries.close(windowID)
            entering = false
            inspector = !inspectorClosed
            if let draft, draft.original == nil, page == .transactions {
                selection = [draft.eventID]
            }
            if let next { begin(.new(next, entryUnits.first { $0.id == selectedUnit } ?? entryUnits.first)) }
        }
    }
}

extension MacLedgerWindow {
    func ledgerPage(_ read: FinancialEngineRead) -> some View {
        let book = read.ledger
        return VStack(spacing: 0) {
            if ledger.bookReadFailed || ledger.entries.unavailable
                || (ledger.retentionUnknown && ledger.pendingEntry == nil)
            {
                HStack {
                    Text(
                        ledger.bookReadFailed || ledger.retentionUnknown
                            ? LocalizedStringKey("The book may be out of date.") : "Drafts unavailable")
                    Button("Retry") {
                        Task {
                            await ledger.reload(); await ledger.entries.refresh()
                        }
                    }
                    .disabled(ledger.changingBook)
                }.padding()
            }
            if let pending = ledger.pendingEntry {
                MacEntryRecovery(ledger: ledger, entry: pending)
            } else if page == .review {
                HStack {
                    Spacer()
                    historyEntry
                }.padding([.horizontal, .top])
                MacAgentReviewView(ledger: ledger).id(book.spaceID)
            } else if page == .transactions {
                MacTransactions(
                    read: read, scopeLabel: recordScope, query: $query, selection: $selection,
                    edit: { begin(.edit($0)) }, editable: canEnter && editor == nil,
                    monthKey: $transactionsMonth, visible: $visibleRecords, searching: searching
                )
                .id(read.basis.storeID)
            } else {
                reportPage(read)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { MacLight(mood: mood).ignoresSafeArea() }
    }
}

extension EnvironmentValues {
    @Entry var macInspectorReserve: CGFloat = 0
}

struct MacSidebarLayout: ViewModifier {
    static let inspectorWidth: CGFloat = 340
    let inspector: Bool
    @Binding var columns: NavigationSplitViewVisibility
    @State private var compact = false
    @State private var collapsedForInspector = false

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: Bool.self) {
                $0.size.width < 1060
            } action: {
                compact = $0
            }
            .onChange(of: compact && inspector) { _, collapse in
                if collapse && columns != .detailOnly {
                    collapsedForInspector = true
                    columns = .detailOnly
                } else if collapsedForInspector {
                    columns = .all
                    collapsedForInspector = false
                }
            }
    }
}
