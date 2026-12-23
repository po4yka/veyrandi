import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacStagePayment: Identifiable {
    let id = UUID()
    let plan: NativePlan
    let unpaid: NativePlanRecords.UnpaidStage

    var payment: NativeEntryPlanPayment {
        .init(plan: plan.id, stage: unpaid.stage.id, refundable: unpaid.stage.refundable)
    }
}

struct MacStageEditor: View {
    let ledger: MacLedger
    let request: MacStagePayment
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State private var loaded = false

    var body: some View {
        VStack(alignment: .leading) {
            Text(verbatim: request.unpaid.stage.name).font(Font.allo(.body, weight: .medium)).padding(.horizontal)
            if let entry = ledger.entries[request.id], let book = ledger.read?.ledger,
                entry.draft?.planPayment == request.payment, entry.ledger === ledger.session
            {
                MacRecordForm(
                    ledger: ledger, entry: entry, book: book, units: MacWindowEntries.activeUnits(in: book)
                ) { _, _ in dismiss() }
            } else if loaded {
                Text("Check the plan, linked payments and the money set aside.")
                Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
            } else {
                ProgressView()
            }
        }
        .frame(minWidth: 420, idealWidth: 490, minHeight: 460, idealHeight: 540)
        .padding(.vertical)
        .interactiveDismissDisabled()
        .task {
            await ledger.entries.beginPayment(request, locale: locale)
            loaded = true
        }
        .onDisappear { Task { await ledger.entries.close(request.id) } }
    }
}

extension MacWindowEntries {
    static func activeUnits(in book: LedgerBook) -> [AccountUnit] {
        let accounts = Set(book.accounts.filter { $0.metadata.state.isActive }.map(\.id))
        return book.units.filter { $0.metadata.state.isActive && accounts.contains($0.account.id) }
    }
}

extension MacLedger {
    func completePayment(_ entry: NativeEntrySession, keepOnlyRecord: Bool) async -> Bool {
        guard entry.saved, canSave, entry.ledger === session, let value = entry.draft,
            let payment = value.planPayment, let prepared = value.prepared, let read,
            read.hasAcceptedReceipt(for: prepared.command, from: prepared.basis)
        else { return false }
        if life == nil || lifeFailed { await loadLife() }
        guard let life, !lifeFailed, entry.ledger === session, self.read?.basis == read.basis,
            life.scope.ownerID == read.basis.principal, life.scope.spaceID == read.basis.spaceID
        else { return false }
        let next: NativePlan
        let command: LedgerCommand?
        if keepOnlyRecord {
            guard let plan = life.book.plans.first(where: { $0.id == payment.plan }) else {
                return await entry.abandonOverviewLink()
            }
            next = NativePlanRecords.planWithoutNewRecord(value.eventID, payment: payment, plan: plan, read: read)
            command = nil
        } else {
            let now = Date()
            guard let day = MacFinancialDateText.localDay(now),
                let link = NativePlanRecords.newRecordLink(
                    value.eventID, payment: payment, plans: life.book.plans, read: read,
                    context: .init(
                        cutoff: day, timeZoneIdentifier: TimeZone.current.identifier,
                        deviceID: entry.ledger.deviceID, at: now))
            else { return false }
            next = link.plan
            command = link.command
        }
        let funding = command.map { NativePlanFundingPrepared(command: $0, expectedBasis: read.basis) }
        guard await savePlan(next, in: life, funding: funding),
            entry.ledger === session, self.life?.scope == life.scope
        else { return false }
        return await entry.abandonOverviewLink()
    }
}

struct MacPaymentRecovery: View {
    let ledger: MacLedger
    let entry: NativeEntrySession
    let finish: () -> Void
    @State private var busy = false
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("The payment is saved. Link it to the plan or keep the record on its own.")
            if failed { Text("Check the plan, linked payments and the money set aside.") }
            Button("Link payment") { complete(false) }.keyboardShortcut(.defaultAction)
            Button("Keep only the record") { complete(true) }
        }.padding().disabled(busy || !ledger.canSave)
    }

    private func complete(_ keep: Bool) {
        guard !busy else { return }
        busy = true
        Task {
            failed = !(await ledger.completePayment(entry, keepOnlyRecord: keep))
            busy = false
            if !failed { finish() }
        }
    }
}
