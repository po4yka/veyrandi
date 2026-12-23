import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacRecordParts: View {
    @Environment(\.locale) private var locale
    let event: LedgerEvent
    let read: FinancialEngineRead
    let ledger: MacLedger
    let history: MacRecordHistory
    @Environment(\.undoManager) private var manager
    @Environment(\.amountsHidden) private var hidden
    @State private var presented: Request?

    private struct Request: Identifiable {
        let id = UUID()
        let event: LedgerEvent
        let read: FinancialEngineRead
        let refund: Money?
    }

    var body: some View {
        if !hidden && event.metadata.state.isActive {
            VStack(alignment: .leading, spacing: 12) { actions }.sheet(item: $presented) { request in
                editor(request).modifier(MacSheetPrivacy())
            }
        }
    }

    @ViewBuilder private var actions: some View {
        if let deposit = NativeDeposit.source(of: event, in: read.ledger) {
            MacDepositDetail(event: event, deposit: deposit, read: read, ledger: ledger)
        }
        if NativeRecordSplit.isSplit(event) { breakdown }
        if NativeRecordSplit.canSplit(event) || NativeRecordSplit.isSplit(event) {
            Button {
                presented = Request(event: event, read: read, refund: nil)
            } label: {
                if NativeRecordSplit.isSplit(event) { Text("Undo split…") } else { Text("Split expense…") }
            }.disabled(!ledger.canSave).accessibilityIdentifier("splitExpense")
        }
        if NativePurchaseRefund.canRefund(event),
            let value = NativePurchaseRefund.remainingIfAvailable(of: event, in: read.ledger)
        {
            LabeledContent("Refundable") { MacMoneyText(money: value) }
            Button("Record a refund…") { presented = Request(event: event, read: read, refund: value) }
                .disabled(!ledger.canSave).accessibilityIdentifier("linkedRefund")
        }
        if !event.content.annotations.refundLinks.isEmpty {
            refundLinks
        }
    }

    @ViewBuilder private func editor(_ request: Request) -> some View {
        if let remaining = request.refund {
            MacLinkedRefund(ledger: ledger, read: request.read, purchase: request.event, remaining: remaining)
        } else {
            MacSplitEditor(
                event: request.event, read: request.read, ledger: ledger,
                history: history, manager: manager)
        }
    }

    private var breakdown: some View {
        let names = MacJournalNames(read.ledger)
        return Section("Parts") {
            ForEach(event.content.classifications, id: \.id) { part in
                VStack(alignment: .leading, spacing: 4) {
                    if let id = part.category?.id, let value = names.categories[id] {
                        Text(verbatim: value)
                    } else {
                        Text("No category")
                    }
                    MacMoneyText(money: part.amount)
                    if let note = part.note { Text(verbatim: note).foregroundStyle(.secondary) }
                }
            }
            ForEach(NativeRecordSplit.transferParts(of: event), id: \.id) { component in
                LabeledContent("Transfer") { MacMoneyText(money: component.amount) }
            }
        }
    }

    private var refundLinks: some View {
        Section("Purchases") {
            ForEach(event.content.annotations.refundLinks.indices, id: \.self) { index in
                let link = event.content.annotations.refundLinks[index]
                if let id = link.purchase?.id,
                    let original = read.ledger.events.first(where: { event in event.components.contains { $0.id == id }
                    })
                {
                    let row = MacTransaction(
                        original, book: read.ledger, names: MacJournalNames(read.ledger), locale: locale)
                    Text(verbatim: row.title)
                    MacFinancialDateText(day: row.date)
                    MacMoneyText(money: link.amount)
                }
            }
        }
    }
}

private struct MacSplitEditor: View {
    enum Target: Hashable {
        case category(EntityID<VeyrandiCore.Category>?)
        case transfer(EntityID<AccountUnit>)
    }

    struct Part: Identifiable {
        let id = UUID()
        var amount = ""
        var target = Target.category(nil)
        var note = ""
    }

    let event: LedgerEvent
    let read: FinancialEngineRead
    let ledger: MacLedger
    let history: MacRecordHistory
    let manager: UndoManager?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var parts = [Part]()
    @State private var issue: Text?
    @State private var busy = false
    private var undo: Bool { NativeRecordSplit.isSplit(event) }
    private var book: LedgerBook { read.ledger }

    private var amounts: [Money] {
        guard let currency = event.components.first?.amount.currency else { return [] }
        return parts.compactMap { LocalizedMoneyInput.money($0.amount, currency: currency, locale: locale) }
    }

    private var remaining: Money? { NativeRecordSplit.remainderIfAvailable(of: event, amounts: amounts) }

    private var hasSpending: Bool {
        parts.contains { part in
            if case .category = part.target { return true }
            return false
        }
    }

    private var ready: Bool {
        undo
            || (amounts.count == parts.count && amounts.allSatisfy(\.isPositive)
                && remaining?.isZero == true && hasSpending)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                if undo { Text("Undo split").fontWeight(.medium) } else { Text("Split expense").fontWeight(.medium) }
                Spacer()
                MacTransactionAmounts(
                    row: MacTransaction(event, book: book, names: MacJournalNames(book), locale: locale))
            }
            if undo {
                Text("Restore the original expense and remove its parts and transfers.")
            } else {
                ScrollView {
                    ForEach($parts) { $part in
                        fields($part)
                        Divider()
                    }
                }.frame(minHeight: 190, idealHeight: 310)
                HStack {
                    Button("Add part", systemImage: "plus") { parts.append(Part()) }
                        .disabled(parts.count >= NativeRecordSplit.maximumParts)
                    Spacer()
                    LabeledContent("Left") { LumenMoneyText(money: remaining, size: .row) }.fixedSize()
                }
            }
            if ledger.read?.basis != read.basis {
                Text("The book changed. Reopen the editor.")
            } else if let issue {
                issue
            }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Confirm") { Task { await save() } }
                    .disabled(!ledger.canSave || ledger.read?.basis != read.basis || !ready)
                    .keyboardShortcut(.defaultAction).accessibilityIdentifier("confirmSplit")
            }
        }
        .padding().frame(minWidth: 560, idealWidth: 660).disabled(busy)
        .onAppear {
            if parts.isEmpty {
                parts = [Part(target: .category(event.content.classifications.first?.category?.id)), Part()]
            }
        }
    }

    private func fields(_ part: Binding<Part>) -> some View {
        let id = part.wrappedValue.id
        let order = parts.firstIndex { $0.id == id } ?? 0
        let names = MacJournalNames(book)
        return VStack {
            HStack {
                TextField("Amount", text: part.amount).frame(width: 112).accessibilityIdentifier("partAmount\(order)")
                Picker("Category or account", selection: part.target) {
                    Text("No category").tag(Target.category(nil))
                    ForEach(
                        book.catalog.categories.filter { $0.metadata.state.isActive && $0.applicability != .income },
                        id: \.id
                    ) { item in
                        Text(verbatim: item.name).tag(Target.category(item.id))
                    }
                    Divider()
                    ForEach(destinations, id: \.id) { unit in
                        Label(names.accounts[unit.id] ?? unit.currency.code, systemImage: "arrow.forward")
                            .tag(Target.transfer(unit.id))
                    }
                }
                Button("Remove", systemImage: "minus.circle") { parts.removeAll { $0.id == id } }
                    .labelStyle(.iconOnly).disabled(parts.count <= 2)
            }
            TextField("Note", text: part.note)
        }.padding(4)
    }

    private var destinations: [AccountUnit] {
        book.units.filter {
            $0.metadata.state.isActive && $0.currency == event.components.first?.amount.currency
                && $0.id != event.movements.first?.accountUnit.id
        }
    }

    private func save() async {
        guard ready, !busy, let device = ledger.session?.deviceID else { return }
        busy = true
        defer { busy = false }
        do {
            let now = Date()
            let command: LedgerCommand
            if undo {
                command = try NativeRecordSplit.undo(event, book: book, deviceID: device, operationID: UUID(), at: now)
            } else {
                let values = zip(parts, amounts).map { part, amount -> NativeRecordSplitPart in
                    switch part.target {
                    case .category(let id):
                        .init(
                            amount: amount, category: id.map { .init(spaceID: book.spaceID, id: $0) }, note: part.note)
                    case .transfer(let id):
                        .init(
                            amount: amount, category: nil, note: part.note,
                            transfer: .init(spaceID: book.spaceID, id: id))
                    }
                }
                command = try NativeRecordSplit.prepare(
                    event, parts: values, book: book, deviceID: device, operationID: UUID(), at: now)
            }
            let action = MacRecordHistory.Action(command: command, basis: read.basis, instant: now, ids: [event.id])
            if await history.apply(action, ledger: ledger, manager: manager) {
                dismiss()
            } else {
                issue = Text("The change could not be saved.")
            }
        } catch { issue = MacFormIssue.failure(error) }
    }
}

enum MacFormIssue {
    static func name(_ text: String) -> Text? {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Text("Enter a name.") : nil
    }

    static func dates(start: FinancialDate, end: FinancialDate) -> Text? {
        end < start ? Text("The end date is before the start date.") : nil
    }

    static func amount(
        _ text: String, in field: Text, currency: Currency, locale: Locale, allowsZero: Bool = false
    ) -> Text? {
        if let money = LocalizedMoneyInput.money(text, currency: currency, locale: locale) {
            if money.isPositive { return nil }
            if allowsZero { return money.isZero ? nil : Text("Enter an amount of zero or more in \(field).") }
            return Text("Enter an amount greater than zero in \(field).")
        }
        let separator = locale.decimalSeparator ?? "."
        let parts = text.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: separator)
        if parts.count == 2, parts[1].count > currency.minorUnits, parts[1].allSatisfy(\.isNumber) {
            if currency.minorUnits == 0 { return Text("Enter an amount without decimals in \(field).") }
            return Text("Use up to \(currency.minorUnits) decimal places in \(field).")
        }
        return Text("Enter an amount in \(field).")
    }

    static func failure(_ error: any Error) -> Text {
        switch error as? DomainValidationError {
        case .precisionLoss: Text("Use fewer decimal places in the amounts.")
        case .currencyMismatch: Text("Use one currency for all amounts.")
        case .invalidValue, .outOfRange: Text("A value is out of range. Reopen the editor and try again.")
        case .conflict, .expired, .invalidState, .scopeMismatch, .missingReference, .duplicateIdentity:
            Text("The book changed. Reopen the editor.")
        case nil: Text("The change could not be prepared. Reopen the editor and try again.")
        }
    }
}
