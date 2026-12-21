#if DEBUG
    import SwiftUI
    import VeyrandiPresentation

    struct PrototypeBookWindow: View {
        @State private var book = PrototypeBook.sample
        @State private var destination: PrototypeDestination? = .transactions
        @State private var selection = Set<PrototypeRecord.ID>()
        @State private var search = ""
        @State private var inspectorShown: Bool
        @State private var editing: Bool
        @State private var amountsHidden: Bool
        @State private var draft: PrototypeRecord.ID?
        @State private var snapshot: PrototypeRecord?
        @State private var undoTarget = PrototypeUndoTarget()
        @State private var pendingTrash: Set<PrototypeRecord.ID>?
        @Environment(\.undoManager) private var undoManager
        private let selectsFirst: Bool

        init(selectsFirst: Bool, edits: Bool, hidden: Bool) {
            self.selectsFirst = selectsFirst
            _inspectorShown = State(initialValue: selectsFirst || edits)
            _editing = State(initialValue: edits)
            _amountsHidden = State(initialValue: hidden)
        }

        var body: some View {
            NavigationSplitView {
                PrototypeSidebar(book: book, destination: $destination)
                    .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260)
            } detail: {
                PrototypeTransactionsPage(
                    book: $book, selection: $selection, search: search, hidden: amountsHidden, editing: editing,
                    onEdit: beginEdit, onTrash: askTrash
                )
                .background { Lumen.page.ignoresSafeArea() }
                .navigationTitle(PrototypeWords.title)
                .navigationSubtitle(PrototypeWords.subtitle)
                .toolbar { toolbar }
                .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
                .searchable(text: $search, placement: .toolbar)
                .inspector(isPresented: $inspectorShown) {
                    PrototypeRecordInspector(
                        book: $book, selection: selection, editing: editing, hidden: amountsHidden,
                        onEdit: beginEdit, onCancel: cancel, onSave: save, onTrash: { askTrash(selection) }
                    )
                    .inspectorColumnWidth(min: 280, ideal: 320, max: 380)
                }
            }
            .onAppear {
                if selectsFirst || editing, let first = book.records.first { selection = [first.id] }
                if editing { snapshot = book.records.first }
            }
            .confirmationDialog(
                pendingTrash?.count == 1 ? PrototypeWords.trashOne : PrototypeWords.trashMany(pendingTrash?.count ?? 0),
                isPresented: Binding {
                    pendingTrash != nil
                } set: {
                    if !$0 { pendingTrash = nil }
                },
                presenting: pendingTrash
            ) { ids in
                Button(PrototypeWords.moveToTrash, role: .destructive) { trash(ids) }
            } message: { _ in
                Text(PrototypeWords.trashUndo)
            }
        }

        @ToolbarContentBuilder private var toolbar: some ToolbarContent {
            ToolbarItem(placement: .navigation) {
                ControlGroup {
                    Button(PrototypeWords.previousMonth, systemImage: "chevron.backward") {}
                    Button(PrototypeWords.nextMonth, systemImage: "chevron.forward") {}.disabled(true)
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button(action: add) {
                    Label(PrototypeWords.add, systemImage: "plus").labelStyle(.titleAndIcon)
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut("n")
            }
            ToolbarItemGroup {
                Button(
                    amountsHidden ? PrototypeWords.showAmounts : PrototypeWords.hideAmounts,
                    systemImage: amountsHidden ? "eye.slash" : "eye"
                ) { amountsHidden.toggle() }
                Button(PrototypeWords.inspector, systemImage: "sidebar.trailing") { inspectorShown.toggle() }
            }
        }

        private func add() {
            let account = book.accounts[0]
            let record = PrototypeRecord(
                id: UUID(), kind: .expense, day: PrototypeBook.today, payee: "", category: "", account: account.name,
                amount: 0, currency: account.currency, note: "")
            book.records.insert(record, at: 0)
            selection = [record.id]
            draft = record.id
            editing = true
            inspectorShown = true
        }

        private func beginEdit() {
            guard selection.count == 1, let record = book.records.first(where: { selection.contains($0.id) }) else {
                return
            }
            snapshot = record
            editing = true
            inspectorShown = true
        }

        private func cancel() {
            if let draft {
                book.records.removeAll { $0.id == draft }
                selection = []
            } else if let snapshot, let index = book.records.firstIndex(where: { $0.id == snapshot.id }) {
                book.records[index] = snapshot
            }
            finish()
        }

        private func finish() {
            draft = nil
            snapshot = nil
            editing = false
        }

        private func askTrash(_ ids: Set<PrototypeRecord.ID>) {
            if !ids.isEmpty { pendingTrash = ids }
        }

        private func trash(_ ids: Set<PrototypeRecord.ID>) {
            let before = book.records
            book.records.removeAll { ids.contains($0.id) }
            selection.subtract(ids)
            finish()
            register(before, PrototypeWords.moveToTrash)
        }

        private func save() {
            var before = book.records
            var name = PrototypeWords.editRecord
            if let draft {
                before.removeAll { $0.id == draft }
                name = PrototypeWords.addRecord
            } else if let snapshot, let index = before.firstIndex(where: { $0.id == snapshot.id }) {
                before[index] = snapshot
            }
            finish()
            register(before, name)
        }

        private func register(_ other: [PrototypeRecord], _ name: String) {
            guard other != book.records else { return }
            undoManager?.registerUndo(withTarget: undoTarget) { _ in
                let current = book.records
                let known = Set(current.map(\.id))
                book.records = other
                let restored = Set(other.map(\.id)).subtracting(known)
                selection = restored.isEmpty ? selection.intersection(Set(other.map(\.id))) : restored
                finish()
                register(current, name)
            }
            undoManager?.setActionName(name)
        }
    }

    final class PrototypeUndoTarget {}

    struct PrototypeSidebar: View {
        let book: PrototypeBook
        @Binding var destination: PrototypeDestination?

        var body: some View {
            List(selection: $destination) {
                Section {
                    ForEach(PrototypeDestination.allCases) { item in
                        Label(item.title, systemImage: item.symbol).tag(item)
                    }
                } header: {
                    Menu {
                        ForEach(book.spaces, id: \.self) { Button($0) {} }
                    } label: {
                        Text(book.space).font(Font.allo(.body, weight: .medium)).foregroundStyle(.primary)
                    }
                    .menuStyle(.button)
                    .buttonStyle(.plain)
                    .padding(.bottom, 8)
                }
                Section {
                    Label(PrototypeWords.review, systemImage: "tray").badge(book.reviewCount)
                }
            }
        }
    }
#endif
