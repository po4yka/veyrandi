import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

enum MacLifeKind: CaseIterable {
    case shopping, weekends, jobs, habits, items

    var title: LocalizedStringKey {
        switch self {
        case .shopping: "Shopping lists"
        case .weekends: "Weekends"
        case .jobs: "Jobs"
        case .habits: "Habits"
        case .items: "Owned items"
        }
    }

    var empty: LocalizedStringKey {
        switch self {
        case .shopping: "No shopping lists yet"
        case .weekends: "No weekends yet"
        case .jobs: "No jobs yet"
        case .habits: "No habits yet"
        case .items: "No items yet"
        }
    }

    func rows(_ book: NativeLifeBook) -> [MacLifeRow] {
        switch self {
        case .shopping: book.shoppingLists.map { .init(id: $0.id, name: $0.name, archived: $0.archived) }
        case .weekends: book.weekendWindows.map { .init(id: $0.id, name: $0.name, archived: $0.archived) }
        case .jobs: book.jobs.map { .init(id: $0.id.rawValue, name: $0.name, archived: $0.archived) }
        case .habits: book.habits.map { .init(id: $0.id.rawValue, name: $0.name, archived: $0.archived) }
        case .items:
            book.ownedItems.map {
                .init(id: $0.id.rawValue, name: $0.name, archived: $0.archived, ended: $0.lastDay != nil)
            }
        }
    }

    func archive(_ row: MacLifeRow, book: inout NativeLifeBook) throws {
        switch self {
        case .shopping:
            guard let index = book.shoppingLists.firstIndex(where: { $0.id == row.id }),
                book.shoppingLists[index].pendingCheckout == nil
            else { throw DomainValidationError.conflict }
            book.shoppingLists[index].archived.toggle()
        case .weekends:
            guard let index = book.weekendWindows.firstIndex(where: { $0.id == row.id }) else {
                throw DomainValidationError.conflict
            }
            book.weekendWindows[index].archived.toggle()
        case .jobs:
            guard let index = book.jobs.firstIndex(where: { $0.id.rawValue == row.id }) else {
                throw DomainValidationError.conflict
            }
            book.jobs[index].archived.toggle()
        case .habits:
            guard let index = book.habits.firstIndex(where: { $0.id.rawValue == row.id }) else {
                throw DomainValidationError.conflict
            }
            book.habits[index].archived.toggle()
        case .items:
            guard let index = book.ownedItems.firstIndex(where: { $0.id.rawValue == row.id }) else {
                throw DomainValidationError.conflict
            }
            book.ownedItems[index].archived.toggle()
        }
    }
}

struct MacLifeRow: Identifiable {
    let id: UUID
    let name: String
    let archived: Bool
    var ended = false
}

struct MacLifeEdit: Identifiable {
    let id = UUID()
    let kind: MacLifeKind
    let life: MacLife
    let row: MacLifeRow?
}

struct MacLifeTools: View {
    let ledger: MacLedger
    let request: MacReport.Request
    @Environment(\.dismiss) private var dismiss
    @State private var kind = MacLifeKind.shopping
    @State private var selection: UUID?
    @State private var editing: MacLifeEdit?
    @State private var archived = false
    @State private var failed = false
    @State private var search = ""

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Picker("Life tools", selection: $kind) {
                    ForEach(MacLifeKind.allCases, id: \.self) { Text($0.title).tag($0) }
                }.pickerStyle(.segmented).labelsHidden()
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            if ledger.lifeFailed {
                Button("Retry") { Task { await ledger.loadLife() } }
            } else if let life = ledger.life, let read = ledger.read, life.scope.spaceID == request.basis.spaceID,
                life.scope.ownerID == request.basis.principal, read.basis.spaceID == life.scope.spaceID
            {
                content(life, read: read)
            } else {
                ProgressView()
            }
        }
        .onChange(of: kind) {
            selection = nil; search = ""
        }
        .frame(minWidth: 740, idealWidth: 900, minHeight: 480, idealHeight: 600)
        .padding().task { await ledger.loadLife() }
        .sheet(item: $editing) { edit in
            MacLifeEditor(ledger: ledger, edit: edit, request: request) { selection = $0 }
                .modifier(MacSheetPrivacy())
        }
        .alert("The book changed. Review the latest data and try again.", isPresented: $failed) {
            Button("Close", role: .cancel) {}
        }
    }

    @ViewBuilder private func content(_ life: MacLife, read: FinancialEngineRead) -> some View {
        let rows = kind.rows(life.book).filter {
            (archived || !$0.archived) && (search.isEmpty || $0.name.containsInSearch(search))
        }
        HStack {
            TextField("Search", text: $search).frame(maxWidth: 280)
            Toggle("Include archived", isOn: $archived)
            Spacer()
            Button("Add", systemImage: "plus") { editing = .init(kind: kind, life: life, row: nil) }
                .disabled(!ledger.canSave).accessibilityIdentifier("lifeAdd")
        }
        HSplitView {
            Table(rows, selection: $selection) {
                TableColumn("Name", value: \.name)
                TableColumn("Status") { row in
                    Text(row.archived ? LocalizedStringKey("Archived") : row.ended ? "Ended" : "Active")
                }.width(86)
            }.alternatingRowBackgrounds(.disabled).frame(minWidth: 250, idealWidth: 300, maxHeight: .infinity)
            if let row = rows.first(where: { $0.id == selection }) {
                VStack {
                    HStack {
                        Text(verbatim: row.name).font(Font.allo(.body, weight: .medium))
                        Spacer()
                        Button("Edit") { editing = .init(kind: kind, life: life, row: row) }.disabled(row.archived)
                        Button(row.archived ? "Restore" : "Archive") {
                            Task {
                                failed = !(await ledger.updateLife(life) { try kind.archive(row, book: &$0) })
                            }
                        }
                    }.disabled(!ledger.canSave)
                    Form {
                        detail(row, life: life, read: read)
                    }.formStyle(.grouped).disabled(row.archived || !ledger.canSave).id(row.id)
                }.padding(.leading).frame(minWidth: 390)
            } else {
                Group {
                    if rows.isEmpty {
                        ContentUnavailableView(
                            search.isEmpty && kind.rows(life.book).isEmpty ? kind.empty : "No matching records",
                            systemImage: search.isEmpty ? "list.bullet" : "magnifyingglass")
                    } else {
                        Color.clear.accessibilityHidden(true)
                    }
                }
                .frame(minWidth: 390, maxWidth: .infinity, maxHeight: .infinity)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder private func detail(_ row: MacLifeRow, life: MacLife, read: FinancialEngineRead) -> some View {
        switch kind {
        case .jobs:
            if let job = life.book.jobs.first(where: { $0.id.rawValue == row.id }) {
                MacJobDetail(ledger: ledger, life: life, job: job, read: read, request: request)
            }
        case .habits:
            if let habit = life.book.habits.first(where: { $0.id.rawValue == row.id }) {
                MacHabitDetail(ledger: ledger, life: life, habit: habit, read: read, request: request)
            }
        case .weekends:
            if let window = life.book.weekendWindows.first(where: { $0.id == row.id }) {
                MacWeekendDetail(window: window, read: read, request: request)
            }
        case .items:
            if let item = life.book.ownedItems.first(where: { $0.id.rawValue == row.id }) {
                MacOwnedDetail(ledger: ledger, life: life, item: item, read: read, request: request)
            }
        case .shopping:
            if let list = life.book.shoppingLists.first(where: { $0.id == row.id }) {
                MacShoppingDetail(ledger: ledger, life: life, list: list, read: read, request: request)
            }
        }
    }
}

extension MacLedger {
    func updateLife(_ life: MacLife, change: (inout NativeLifeBook) throws -> Void) async -> Bool {
        var value = life.book
        do {
            try change(&value)
            try value.validate()
            return await saveLife(value, scope: life.scope)
        } catch { return false }
    }
}
