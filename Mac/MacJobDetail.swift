import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacJobDetail: View {
    let ledger: MacLedger
    let life: MacLife
    let job: NativeJob
    let read: FinancialEngineRead
    let request: MacReport.Request
    @State private var editor: MacJobEdit?
    @State private var failed = false

    var body: some View {
        Section("Earnings") {
            if let summary = NativeWorkRecords.summaryIfAvailable(job, read: read, cutoff: request.today) {
                LabeledContent("Net pay") {
                    LumenMoneyText(money: summary.net, size: .row, estimated: true).accessibilityIdentifier("jobNet")
                }
                LabeledContent("Gross pay") { LumenMoneyText(money: summary.gross, size: .row, estimated: true) }
                LabeledContent("Received") { LumenMoneyText(money: summary.received, size: .row) }
                if let hours = summary.paidHours.quantizedValueIfRepresentable(using: .hundredths) {
                    LabeledContent("Paid hours") { Text(hours.decimalValue, format: .number) }
                }
            } else {
                Text("Unavailable")
            }
        }
        Section("Pay terms") {
            ForEach(job.terms) { term in
                HStack {
                    MacFinancialDateText(day: term.starts)
                    Spacer()
                    LumenMoneyText(money: rate(term.definition.basis), size: .row)
                    Button("Edit") { editor = .init(life: life, job: job, entry: .pay(term)) }
                }
            }
            Button("Add pay terms") { editor = .init(life: life, job: job, entry: .pay(nil)) }
        }
        Section("Shifts") {
            ForEach(job.shifts.sorted { $0.details.startedAt > $1.details.startedAt }) { shift in
                HStack {
                    Text(shift.details.startedAt, format: .dateTime.day().month().hour().minute())
                    Text(shift.details.endedAt, format: .dateTime.day().month().hour().minute())
                    Spacer()
                    if shift.removedAt == nil {
                        Button("Edit") { editor = .init(life: life, job: job, entry: .shift(shift)) }
                    }
                    Button(shift.removedAt == nil ? "Remove" : "Restore") {
                        update {
                            try $0.setShiftRemoved(shift.id, jobID: job.id, at: shift.removedAt == nil ? Date() : nil)
                        }
                    }
                }
            }
            Button("Add shift") { editor = .init(life: life, job: job, entry: .shift(nil)) }.disabled(job.terms.isEmpty)
        }
        Section("Income records") {
            ForEach(job.receipts) { link in
                HStack {
                    MacLinkedRecord(link: link, book: read.ledger)
                    Spacer()
                    Button("Unlink") { update { try $0.unlinkReceipt(link.component, jobID: job.id) } }
                }
            }
            MacRecordLinkMenu(
                sources: NativeWorkRecords.receiptSources(
                    for: job, among: life.book.jobs, in: read.ledger, today: request.today),
                book: read.ledger
            ) { link in update { try $0.linkReceipt(link, jobID: job.id) } }
        }
        .sheet(item: $editor) { edit in
            MacJobEditor(ledger: ledger, edit: edit, request: request).modifier(MacSheetPrivacy())
        }
        .alert("Check the shift and pay terms.", isPresented: $failed) { Button("Close", role: .cancel) {} }
    }

    private func rate(_ basis: PayBasis) -> Money {
        switch basis {
        case .hourly(let money), .fixed(let money), .piece(let money, _): money
        }
    }

    private func update(_ action: @escaping (inout NativeLifeBook) throws -> Void) {
        Task { failed = !(await ledger.updateLife(life, change: action)) }
    }
}

struct MacLinkedRecord: View {
    let link: NativeLifeRecordLink
    let book: LedgerBook
    var body: some View {
        if let event = book.events.first(where: { $0.id == link.event && $0.metadata.state.isActive }),
            let component = event.components.first(where: { $0.id == link.component && $0.metadata.state.isActive })
        {
            Text(verbatim: NativeSourceRecords.title(of: event, in: book))
            MacFinancialDateText(day: event.dates.financialDate)
            LumenMoneyText(money: component.amount, size: .row)
        } else {
            Text("Unavailable")
        }
    }
}

struct MacRecordLinkMenu: View {
    let sources: [NativeSourceRecords.Source]
    let book: LedgerBook
    let select: (NativeLifeRecordLink) -> Void

    var body: some View {
        Menu("Link record") {
            ForEach(sources) { source in
                let link = NativeLifeRecordLink(event: source.event.id, component: source.id)
                Button {
                    select(link)
                } label: {
                    MacLinkedRecord(link: link, book: book)
                }
            }
        }.disabled(sources.isEmpty)
    }
}
