import AppKit
import SwiftUI
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

enum MacSelectionCommand: Equatable {
    case trash, change, restore(LedgerTrashEntry)

    var snapshots: [CapitalSnapshot] {
        if case .restore(let entry) = self { return entry.snapshots }
        return []
    }
}

struct MacSelectionActions: ViewModifier {
    let ledger: MacLedger
    let history: MacRecordHistory
    let available: Bool
    let statementUnit: EntityID<AccountUnit>?
    let covered: Bool
    let visible: MacRecordHistory.IDs
    @Binding var selection: MacRecordHistory.IDs
    @Binding var hidden: Bool
    @Binding var locked: Bool
    @State private var review: MacSelectionReview?
    @State private var exportFailed = false
    @State private var exporting = false
    @Environment(\.locale) private var locale
    @Environment(\.undoManager) private var manager

    func body(content: Content) -> some View {
        content
            .toolbar {
                if !covered {
                    ToolbarItem {
                        Menu("Record actions", systemImage: "ellipsis.circle") {
                            Group {
                                Button("Change records…") { commands?.wrappedValue = .change }
                                Button("Move to Trash") { commands?.wrappedValue = .trash }
                            }.disabled(commands == nil)
                            Button("Export records…") { exportAction?.wrappedValue = true }
                                .disabled(exportAction == nil)
                            Button("Save PDF…") { pdfAction?.wrappedValue = true }.disabled(pdfAction == nil)
                            trash
                        }.labelStyle(.iconOnly).help("Record actions")
                    }
                }
            }
            .focusedSceneValue(\.macSelection, commands)
            .focusedSceneValue(\.macExport, exportAction)
            .focusedSceneValue(\.macPDF, pdfAction)
            .sheet(item: $review) { value in
                if covered || hidden {
                    Label("Veyrandi", systemImage: "eye.slash").padding(32)
                } else {
                    MacChangeReview(review: value, ledger: ledger, history: history, manager: manager)
                }
            }
            .onChange(of: ledger.read?.basis.storeID) { _, _ in
                manager?.removeAllActions(withTarget: history)
                review = nil
            }
            .alert(
                "The records could not be changed. Check the current book.",
                isPresented: Binding(
                    get: { !covered && history.failed }, set: { history.failed = $0 })
            ) {
                Button("OK") {}
            }
            .alert("Could not export the records.", isPresented: $exportFailed) { Button("OK") {} }
    }

    @ViewBuilder private var trash: some View {
        if let read = ledger.read, let device = ledger.session?.deviceID {
            Menu("Trash") {
                ForEach(read.ledger.trash, id: \.group.id) { item in
                    Button {
                        review = MacSelectionReview(
                            command: .restore(item), read: read, device: device,
                            ids: Set(item.priorEvents.map(\.id)))
                    } label: {
                        Text(item.group.removedAt, format: .dateTime.day().month().year().hour().minute())
                        if let note = item.priorEvents.first?.content.note {
                            Text(verbatim: note)
                        } else if let snapshot = item.snapshots.first {
                            MacFinancialDateText(day: snapshot.date)
                        }
                    }
                }
            }.disabled(hidden || !ledger.canSave || read.ledger.trash.isEmpty)
        }
    }

    private var commands: Binding<MacSelectionCommand?>? {
        guard available, !covered, !hidden, !selection.isEmpty, selection.isSubset(of: visible), ledger.canSave,
            review == nil
        else { return nil }
        return Binding(
            get: { nil },
            set: { request in
                guard let request, let read = ledger.read, let device = ledger.session?.deviceID else { return }
                review = MacSelectionReview(command: request, read: read, device: device, ids: selection)
            })
    }

    private var exportAction: Binding<Bool>? { fileAction(pdf: false) }
    private var pdfAction: Binding<Bool>? { fileAction(pdf: true) }

    private func fileAction(pdf: Bool) -> Binding<Bool>? {
        guard !covered, !hidden, !locked, !exporting, review == nil, !ledger.bookReadFailed,
            let read = ledger.read
        else { return nil }
        let file: MacRecordFile
        if pdf, let statementUnit, let today = MacFinancialDateText.localDay(Date()) {
            file = .statement(statementUnit, today)
        } else {
            guard available, !visible.isEmpty, selection.isSubset(of: visible) else { return nil }
            let ids = selection.isEmpty ? visible : selection
            file = pdf ? .records(ids) : .csv(ids)
        }
        return Binding(get: { false }, set: { _ in Task { await export(file, read: read) } })
    }

    private func scope(of file: MacRecordFile) -> String {
        let key: String.LocalizationValue =
            switch file {
            case .statement: "The file holds the statement of this account."
            case .csv, .records:
                selection.isEmpty
                    ? "The file holds the records that the list shows now." : "The file holds the selected records."
            }
        return String(localized: LocalizedStringResource(key, locale: locale))
    }

    private func export(_ file: MacRecordFile, read: FinancialEngineRead) async {
        guard !exporting, !locked, !hidden, NSApp.isActive else { return }
        guard let request = ledger.exportRequest(for: read.basis) else { exportFailed = true; return }
        exporting = true
        defer { exporting = false }
        let panel = NSSavePanel()
        panel.allowedContentTypes = file.isPDF ? [.pdf] : [.commaSeparatedText]
        panel.nameFieldStringValue = file.isPDF ? "Veyrandi.pdf" : "Veyrandi.csv"
        panel.message = scope(of: file)
        guard await panel.begin() == .OK, let url = panel.url else { return }
        do {
            let locale = locale
            let bytes = try await request.prepare { try file.render(book: $0, locale: locale) }
            guard NSApp.isActive, !locked, !hidden, !ledger.bookReadFailed, ledger.read?.basis == read.basis else {
                throw DomainValidationError.conflict
            }
            try bytes.write(to: url, options: .atomic)
        } catch { exportFailed = true }
    }
}

struct MacSelectionReview: Identifiable {
    let id = UUID()
    let command: MacSelectionCommand
    let read: FinancialEngineRead
    let device: UUID
    let ids: MacRecordHistory.IDs

    func prepare(_ change: NativeRecordEditChange?) throws -> MacRecordHistory.Action? {
        let book = read.ledger
        let references = ids.map { ScopedReference<LedgerEvent>(spaceID: book.spaceID, id: $0) }
        let instant = Date()
        let operation = UUID()
        switch command {
        case .trash:
            let value = try NativeRecordActions.trash(
                references, book: book, deviceID: device, operationID: operation, at: instant)
            guard case .trashEvents(let removed, let snapshots) = value.operations.first, snapshots.isEmpty else {
                throw DomainValidationError.conflict
            }
            return .init(command: value, basis: read.basis, instant: instant, ids: removed)
        case .change:
            guard let change else { return nil }
            let plan = try NativeRecordEdit.prepare(
                change, records: references, book: book, deviceID: device, operationID: operation, at: instant)
            guard let value = plan.command else { return nil }
            return .init(command: value, basis: read.basis, instant: instant, ids: Set(plan.changed.map(\.id)))
        case .restore(let entry):
            guard book.trash.contains(entry) else { throw DomainValidationError.conflict }
            let restore = try NativeRecordActions.restore(
                .init(spaceID: book.spaceID, id: entry.group.id), book: book, deviceID: device,
                operationID: operation, at: instant)
            return .init(command: restore, basis: read.basis, instant: instant, ids: ids)
        }
    }
}

struct MacChangeReview: View {
    @Environment(\.locale) private var locale
    let review: MacSelectionReview
    let ledger: MacLedger
    let history: MacRecordHistory
    let manager: UndoManager?
    @State private var change: NativeRecordEditChange?
    @State private var action: MacRecordHistory.Action?
    @State private var unavailable = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title).font(Font.allo(.body, weight: .medium))
            if review.command == .change { choices }
            if let action { changes(action) }
            if unavailable || ledger.read?.basis != review.read.basis {
                Text("The records could not be changed. Check the current book.")
            }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button(title, role: review.command == .trash ? .destructive : nil) {
                    guard let action else { return }
                    Task {
                        _ = await history.apply(action, ledger: ledger, manager: manager)
                        dismiss()
                    }
                }
                .disabled(!ledger.canSave || ledger.read?.basis != review.read.basis || action == nil)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24).frame(width: 460)
        .onChange(of: change, initial: true) { _, next in
            do {
                action = try review.prepare(next)
                unavailable = action == nil && next != nil
            } catch { action = nil; unavailable = true }
        }
    }

    private func changes(_ action: MacRecordHistory.Action) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            let snapshots = review.command.snapshots
            LabeledContent(
                "Records to change", value: (action.ids.count + snapshots.count).formatted(.number.locale(locale))
            )
            let omitted = review.ids.subtracting(action.ids).count
            if omitted > 0 { LabeledContent("Unchanged", value: omitted.formatted(.number.locale(locale))) }
            let book = review.read.ledger
            let names = MacJournalNames(book)
            List {
                ForEach(book.events.filter { action.ids.contains($0.id) }, id: \.id) { event in
                    let row = MacTransaction(event, book: book, names: names, locale: locale)
                    HStack {
                        Text(verbatim: row.title)
                        Spacer()
                        MacTransactionAmounts(row: row)
                    }
                }
                ForEach(snapshots, id: \.id) { snapshot in
                    HStack {
                        Text("Net worth")
                        MacFinancialDateText(day: snapshot.date)
                        Spacer()
                        LumenMoneyText(money: snapshot.netWorth, size: .row, estimated: snapshot.estimates.netWorth)
                    }
                }
            }.frame(minHeight: 100, maxHeight: 240)
        }
    }

    private var title: LocalizedStringKey {
        switch review.command {
        case .change: "Change records"
        case .restore: "Restore"
        default: "Move to Trash"
        }
    }

    private var choices: some View {
        let book = review.read.ledger
        let names = MacJournalNames(book)
        return Picker("selection.change", selection: $change) {
            Text("Choose a change").tag(Optional<NativeRecordEditChange>.none)
            Section("Category") {
                Text("Clear category").tag(Optional(NativeRecordEditChange.category(nil)))
                ForEach(book.catalog.categories.filter { $0.metadata.state.isActive }, id: \.id) { category in
                    Text(verbatim: category.name)
                        .tag(Optional(NativeRecordEditChange.category(.init(spaceID: book.spaceID, id: category.id))))
                }
            }
            Section("Account") {
                ForEach(book.units.filter { $0.metadata.state.isActive }, id: \.id) { unit in
                    Text(verbatim: (names.accounts[unit.id] ?? "") + " · " + unit.currency.code)
                        .tag(Optional(NativeRecordEditChange.account(.init(spaceID: book.spaceID, id: unit.id))))
                }
            }
            Section("Tags") {
                Text("Clear tags").tag(Optional(NativeRecordEditChange.tags([])))
                ForEach(book.catalog.tags.filter { $0.metadata.state.isActive }, id: \.id) { tag in
                    Text(verbatim: tag.name)
                        .tag(Optional(NativeRecordEditChange.addTags([.init(spaceID: book.spaceID, id: tag.id)])))
                }
            }
        }
    }
}

extension Set {
    subscript(includes value: Element) -> Bool {
        get { contains(value) }
        set {
            if newValue { insert(value) } else { remove(value) }
        }
    }
}
