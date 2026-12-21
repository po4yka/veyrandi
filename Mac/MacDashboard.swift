import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

extension MacLedger {
    func loadDashboard() async {
        if life != nil || lifeFailed { await loadLife() }
        guard let read, let repository, let store, let book = books.first(where: { $0.spaceID == read.basis.spaceID })
        else { return }
        let scope = NativeOverviewScope(ownerID: read.basis.principal, spaceID: read.basis.spaceID)
        do {
            let source = try SwiftDataOverviewStore(
                storeURL: book.storeURL(.overview, in: store.root), ledger: repository)
            let value = try await source.read(scope: scope)
            guard self.repository === repository, self.read?.basis.principal == scope.ownerID, value.scope == scope
            else { return }
            if let dashboard, dashboard.scope == scope, dashboard.revision > value.revision { return }
            dashboard = value
            dashboardFailed = false
        } catch {
            guard self.repository === repository else { return }
            dashboardFailed = true
        }
    }

    func saveDashboard(_ value: NativeOverviewState) async -> Bool {
        guard canSave, let store, let repository, let read, read.basis.principal == value.scope.ownerID,
            read.basis.spaceID == value.scope.spaceID, dashboard?.revision == value.revision,
            let book = books.first(where: { $0.spaceID == value.scope.spaceID })
        else { return false }
        var saved = false
        await changeRecords {
            do {
                let source = try SwiftDataOverviewStore(
                    storeURL: book.storeURL(.overview, in: store.root), ledger: repository)
                let accepted = try await source.save(value, expectedRevision: value.revision)
                guard self.repository === repository, accepted.scope == value.scope else { return false }
                self.dashboard = accepted
                self.dashboardFailed = false
                saved = true
                return true
            } catch {
                self.dashboardFailed = true
                return false
            }
        }
        return saved
    }

    var chartMode: Binding<Bool> {
        Binding(
            get: { self.dashboard?.cashFlowMode == .flow },
            set: { enabled in
                guard let value = self.dashboard else { return }
                Task {
                    do {
                        let next = try value.replacing(cashFlowMode: enabled ? .flow : .overTime)
                        if !(await self.saveDashboard(next)) && self.dashboard?.scope == value.scope {
                            self.dashboardFailed = true
                        }
                    } catch { self.dashboardFailed = true }
                }
            })
    }
}

struct MacDashboardEditor: View {
    let ledger: MacLedger
    @Environment(MacTimeDisplay.self) private var display
    @State var initial: NativeOverviewState
    @Environment(\.dismiss) private var dismiss
    @State private var draft: [DashboardBlock] = []
    @State private var failed = false
    @State private var saving = false

    private var available: [DashboardBlockKind] {
        DashboardBlockKind.allCases.filter { kind in
            (kind != .dayCount || (ledger.isPersonalBook && display.available)) && kind.macTitle != nil
                && !draft.contains { $0.kind == kind }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Customize Overview").font(Font.allo(.body, weight: .medium))
            List {
                ForEach(draft, id: \.kind) { item in
                    if let label = item.kind.macTitle {
                        row(item, label: label)
                            .disabled(item.kind == .dayCount && !(ledger.isPersonalBook && display.available))
                    }
                }.onMove { indices, destination in draft.move(fromOffsets: indices, toOffset: destination) }
            }.disabled(saving)
            if failed || ledger.dashboard?.revision != initial.revision {
                Text("The overview changed or could not be saved. Reopen the editor to load the latest version.")
            }
            HStack {
                if !available.isEmpty {
                    Menu("Add blocks") {
                        ForEach(available, id: \.self) { kind in
                            if let title = kind.macTitle {
                                Button(title) { draft.append(DashboardBlock(kind: kind)) }
                            }
                        }
                    }.fixedSize()
                }
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") { save() }.keyboardShortcut(.defaultAction)
                    .disabled(!ledger.canSave || ledger.dashboard?.revision != initial.revision)
            }.disabled(saving)
        }
        .padding().frame(minWidth: 390, minHeight: 420)
        .onAppear { draft = initial.blocks }
        .onChange(of: ledger.dashboard?.scope) { dismiss() }
    }

    private func row(_ block: DashboardBlock, label: LocalizedStringKey) -> some View {
        HStack {
            Toggle(
                label,
                isOn: Binding(
                    get: { !block.hidden },
                    set: { visible in
                        guard let index = draft.firstIndex(where: { $0.kind == block.kind }) else { return }
                        draft[index] = DashboardBlock(kind: block.kind, hidden: !visible)
                    }))
            Spacer()
            if let index = draft.firstIndex(where: { $0.kind == block.kind }) {
                Button("Move up", systemImage: "chevron.up") { move(index, step: -1) }
                    .labelStyle(.iconOnly).disabled(peer(index, step: -1) == nil)
                Button("Move down", systemImage: "chevron.down") { move(index, step: 1) }
                    .labelStyle(.iconOnly).disabled(peer(index, step: 1) == nil)
            }
        }.buttonStyle(.borderless)
    }

    private func peer(_ index: Int, step: Int) -> Int? {
        stride(from: index + step, through: step > 0 ? draft.count - 1 : 0, by: step)
            .first { draft.indices.contains($0) && draft[$0].kind.macTitle != nil }
    }

    private func move(_ index: Int, step: Int) {
        guard let target = peer(index, step: step) else { return }
        draft.swapAt(index, target)
    }

    private func save() {
        saving = true
        Task {
            defer { saving = false }
            do {
                let proposed = try initial.replacing(blocks: draft)
                if await ledger.saveDashboard(proposed) {
                    dismiss()
                } else {
                    failed = true; await ledger.loadDashboard()
                }
            } catch { failed = true }
        }
    }
}

extension DashboardBlockKind {
    var macTitle: LocalizedStringKey? {
        switch self {
        case .accounts: "Accounts"
        case .cashFlow: "Cash flow"
        case .week: "Week"
        case .topSpending: "Top spending"
        case .netWorth: "Net worth"
        case .assets: "Assets"
        case .liabilities: "Liabilities"
        case .goals: "Goals"
        case .upcomingPayments: "Upcoming payments"
        case .categories: "Categories"
        case .budget: "Budgets"
        case .subscriptions: "Subscriptions"
        case .plans: "Payments"
        case .capital: "Capital"
        case .debt: "Debts"
        case .context: "Trips"
        case .insights: "Insight"
        case .dayCount: "Life-time estimate"
        }
    }
}

extension MacLedger {
    var isPersonalBook: Bool {
        guard let book = books.first(where: { $0.spaceID == read?.basis.spaceID }) else { return false }
        if case .current = book.location { return true }
        return false
    }

    func showDayCount() async -> Bool {
        guard let value = dashboard, canSave, isPersonalBook else { return false }
        if value.blocks.contains(where: { $0.kind == .dayCount }) { return true }
        var blocks = value.blocks
        var index = min(1, blocks.count)
        while index < blocks.count, blocks[index].kind.macTile { index += 1 }
        blocks.insert(.init(kind: .dayCount), at: index)
        do {
            return await saveDashboard(try value.replacing(blocks: blocks))
        } catch { return false }
    }
}

extension DashboardBlockKind {
    var macTile: Bool {
        switch self {
        case .week, .topSpending, .netWorth, .assets, .liabilities, .goals: true
        default: false
        }
    }
}
