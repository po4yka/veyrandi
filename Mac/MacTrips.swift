import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacTrips: View {
    let ledger: MacLedger
    let request: MacReport.Request
    let showRecords: MacShowRecords
    @State private var selected: UUID?
    @Environment(\.macTripSheet) private var sheet
    @State private var includeClosed = false
    @State private var search = ""
    @State private var failed = false
    @State private var removing: MacTripEdit?

    var body: some View {
        VStack(spacing: 12) {
            if let value = ledger.dashboard, let read = ledger.read, value.scope.spaceID == request.basis.spaceID,
                value.scope.ownerID == request.basis.principal, value.scope.accepts(read)
            {
                table(value, read: read)
            } else {
                ContentUnavailableView("Unavailable", systemImage: "suitcase")
            }
        }
        .confirmationDialog(
            "Remove this trip and keep its records?",
            isPresented: Binding(
                get: { removing != nil }, set: { if !$0 { removing = nil } }), presenting: removing
        ) { edit in
            Button("Remove", role: .destructive) {
                Task { failed = !(await ledger.saveTrip(nil, replacing: edit)) }
            }
        }
        .alert("The book changed. Review the latest data and try again.", isPresented: $failed) {
            Button("Reload Overview settings") { Task { await ledger.loadDashboard() } }
        }
    }

    private func open(_ edit: MacTripEdit) {
        sheet?.wrappedValue = MacTripSheet(edit: edit, request: request) { selected = $0 }
    }

    @ViewBuilder private func table(_ value: NativeOverviewState, read: FinancialEngineRead) -> some View {
        let trips = value.trips.filter {
            (includeClosed || !$0.isClosed) && (search.isEmpty || $0.definition.name.containsInSearch(search))
        }.sorted { $0.definition.dates.start > $1.definition.dates.start }
        HStack {
            TextField("Search", text: $search).frame(maxWidth: 280)
            Toggle("Include closed trips", isOn: $includeClosed)
            Spacer()
            Button("New trip or event", systemImage: "plus") { open(.init(value: value, read: read, trip: nil)) }
                .disabled(!ledger.canSave).accessibilityIdentifier("newTrip")
        }
        if value.trips.isEmpty {
            ContentUnavailableView {
                Label("No trips or events yet", systemImage: "suitcase")
            } actions: {
                Button("New trip or event") { open(.init(value: value, read: read, trip: nil)) }
                    .disabled(!ledger.canSave)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            split(trips, value: value, read: read)
        }
    }

    private func split(_ trips: [NativeOverviewTrip], value: NativeOverviewState, read: FinancialEngineRead)
        -> some View
    {
        HSplitView {
            Table(trips, selection: $selected) {
                TableColumn("Name", value: \.definition.name)
                TableColumn("Starts") { trip in MacFinancialDateText(day: trip.definition.dates.start) }
                TableColumn("Budget") { trip in
                    LumenMoneyText(money: trip.definition.budget, size: .row)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }.alignment(.trailing)
            }.alternatingRowBackgrounds(.disabled).frame(minWidth: 300)
            if let trip = trips.first(where: { $0.id == selected }) {
                let edit = MacTripEdit(value: value, read: read, trip: trip)
                VStack {
                    HStack {
                        Button("Edit") { open(edit) }.disabled(trip.isClosed)
                        Button(trip.isClosed ? "Reopen" : "Close trip or event") {
                            guard let next = trip.togglingClosedIfAvailable() else { failed = true; return }
                            Task { failed = !(await ledger.saveTrip(next, replacing: edit)) }
                        }
                        Spacer()
                        Button("Remove", role: .destructive) { removing = edit }
                    }.disabled(!ledger.canSave)
                    MacTripDetail(ledger: ledger, edit: edit, trip: trip, request: request) {
                        showRecords($0, name: Text(verbatim: trip.definition.name))
                    }.id(trip.id)
                }.frame(minWidth: 385).padding(.leading)
            } else {
                Color.clear.accessibilityHidden(true).frame(minWidth: 385)
            }
        }
        .frame(maxHeight: .infinity)
        .onChange(of: trips.map(\.id), initial: true) { _, ids in
            if !ids.contains(where: { $0 == selected }) { selected = ids.first }
        }
    }
}

struct MacTripSheet: Identifiable {
    let edit: MacTripEdit
    let request: MacReport.Request
    let saved: (UUID) -> Void
    var id: UUID { edit.id }
}

@MainActor extension MacTripSheet {
    func editor(_ ledger: MacLedger) -> some View {
        MacTripEditor(ledger: ledger, edit: edit, request: request, saved: saved).modifier(MacSheetPrivacy())
    }
}

extension EnvironmentValues {
    @Entry var macTripSheet: Binding<MacTripSheet?>?
}

struct MacTripEdit: Identifiable {
    let id = UUID()
    let value: NativeOverviewState
    let read: FinancialEngineRead
    let trip: NativeOverviewTrip?
}

extension MacLedger {
    func saveTrip(_ next: NativeOverviewTrip?, replacing edit: MacTripEdit) async -> Bool {
        guard read?.basis == edit.read.basis, dashboard == edit.value, canSave else { return false }
        do {
            var trips = edit.value.trips
            if let next {
                let retained = edit.trip?.linkedEventIDs ?? []
                let added = next.linkedEventIDs.subtracting(retained)
                try next.with(linkedEventIDs: added).requireValidLinks(in: edit.read, scope: edit.value.scope)
                guard !trips.contains(where: { $0.id != next.id && !$0.linkedEventIDs.isDisjoint(with: added) })
                else { return false }
                if let position = trips.firstIndex(where: { $0.id == next.id }) {
                    trips[position] = next
                } else {
                    trips.append(next)
                }
            } else if let old = edit.trip {
                trips.removeAll { $0.id == old.id }
            } else {
                return false
            }
            return await saveDashboard(try edit.value.replacing(trips: trips))
        } catch { return false }
    }
}

struct MacTripDetail: View {
    let ledger: MacLedger
    let edit: MacTripEdit
    let trip: NativeOverviewTrip
    let request: MacReport.Request
    let records: ([EntityID<LedgerEvent>]) -> Void
    @State private var confirming = false
    @State private var failed = false
    private var sharing: NativeTripSharing { trip.extras.sharing }

    var body: some View {
        Form {
            Section {
                LabeledContent("Starts") { MacFinancialDateText(day: trip.definition.dates.start) }
                LabeledContent("Ends") { MacFinancialDateText(day: trip.definition.dates.end) }
                if let projection = NativeOverviewTripProjection.calculateIfAvailable(
                    trip: trip, read: edit.read, today: request.today, rates: request.preferences.activeRates)
                {
                    LabeledContent("Spent") {
                        LumenMoneyText(
                            money: projection.spent?.money, currency: trip.definition.budget.currency,
                            size: .row, estimated: projection.isEstimated)
                    }
                    if !projection.unavailableEventIDs.isEmpty || !projection.uncountedEventIDs.isEmpty {
                        Text("Some linked records are not included.")
                    }
                } else {
                    Text("Unavailable")
                }
                Button("Show records") { records(trip.linkedEventIDs.map { EntityID<LedgerEvent>($0) }) }
                    .disabled(trip.linkedEventIDs.isEmpty)
            }
            if !trip.extras.categoryPlan.isEmpty,
                let result = NativeTripCategorySpending.readIfAvailable(
                    trip: trip, read: edit.read, today: request.today, rates: request.preferences.activeRates)
            {
                Section("Category plan") {
                    ForEach(result.rows) { row in
                        if let category = edit.read.ledger.catalog.categories.first(where: { $0.id == row.category }) {
                            LabeledContent(category.name) {
                                LumenMoneyText(money: row.spent, size: .row)
                                Text(verbatim: "/")
                                LumenMoneyText(money: row.planned, size: .row)
                            }
                        }
                    }
                    LabeledContent("Other") { LumenMoneyText(money: result.other, size: .row) }
                }
            }
            if sharing.isShared { balances }
        }.formStyle(.grouped)
            .alert("Changes were not saved", isPresented: $failed) { Button("Close", role: .cancel) {} }
    }

    @ViewBuilder private var balances: some View {
        if let balances = NativeTripBalance.balancesIfAvailable(trip, ledger: edit.read.ledger, today: request.today) {
            ForEach(balances, id: \.currency.code) { balance in
                Section {
                    ForEach(sharing.members.indices, id: \.self) { index in
                        LabeledContent(sharing.members[index]) { LumenMoneyText(money: balance.net[index], size: .row) }
                    }
                    ForEach(balance.transfers.indices, id: \.self) { index in
                        let transfer = balance.transfers[index]
                        HStack {
                            Text(verbatim: sharing.members[transfer.from])
                            Image(systemName: "arrow.forward")
                            Text(verbatim: sharing.members[transfer.recipient])
                            Spacer()
                            LumenMoneyText(money: transfer.amount, size: .row)
                        }
                    }
                } header: {
                    Text(verbatim: balance.currency.code)
                }
            }
            let transfers = balances.flatMap(\.transfers)
            if !transfers.isEmpty && !trip.isClosed {
                Button("Mark as settled") { confirming = true }.disabled(!ledger.canSave)
                    .confirmationDialog(
                        "Confirm that everyone settled up, without changing account balances?",
                        isPresented: $confirming, presenting: transfers
                    ) { items in Button("Confirm") { settle(items) } }
            }
        } else {
            Text("Unavailable")
        }
    }

    private func settle(_ items: [NativeTripTransfer]) {
        guard
            let next = NativeTripSharing.ifValid(
                members: sharing.members, payers: sharing.payers,
                settlements: sharing.settlements + [.init(day: request.today, transfers: items)]),
            let changed = trip.replacingExtrasIfAvailable(
                .init(travelCurrency: trip.extras.travelCurrency, sharing: next, categoryPlan: trip.extras.categoryPlan)
            )
        else { failed = true; return }
        Task { failed = !(await ledger.saveTrip(changed, replacing: edit)) }
    }
}
