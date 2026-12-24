import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacBudgetCash: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let budget: NativeCashBudgetSource
    let period: BudgetPeriod
    let run: FundingRun
    @Environment(\.locale) private var locale
    @State private var action: Action?
    @State private var proposal: NativeCashBudgetProposalInput?
    @State private var allocation: FundingAllocation?
    @State private var amount = ""
    @State private var source = FundingSource.pool
    @State private var destination: EntityID<BudgetPeriod>?
    @State private var expense: EntityID<EventComponent>?
    @State private var confirmed = false
    @State private var issue: Text?
    @State private var review: LedgerCommand?
    @State private var preview: NativeCashBudgetMovePreview?

    private enum Action: String {
        case reserve = "Set aside money", release = "Free up money set aside", move = "Move money set aside", consume =
            "Use money set aside"
    }
    private struct Actual {
        let event: LedgerEvent
        let component: EventComponent
    }
    private var currency: Currency { budget.plan.budget.definition.currency }
    private var available: [FundingAllocation] {
        read.ledger.planning.allocations.filter {
            $0.target.id == budget.target.id && $0.period == period.definition.dates && $0.metadata.state.isActive
                && run.outstanding[$0.id]?.isPositive == true
        }
    }
    private var destinations: [NativeCashBudgetSource] {
        NativeCashBudgetFunding.sources(in: read.ledger, currency: currency).filter {
            $0.plan.periods.contains { $0.metadata.state.isActive && $0.id != period.id }
        }
    }

    var body: some View {
        Section {
            Text(verbatim: budget.category.name)
            if run.isComplete {
                LabeledContent("Available money") { LumenMoneyText(money: run.unassigned, size: .row) }
            } else {
                Text(incomplete).accessibilityIdentifier("cashBlocked")
            }
            if let selection = Binding($proposal) {
                MacBudgetProposal(ledger: ledger, read: read, input: selection) { proposal = nil }
            } else if let action {
                editor(action)
            } else {
                Button("Set aside money") { begin(.reserve) }.disabled(!ledger.canSave || !run.isComplete)
                    .accessibilityIdentifier("reserveCash")
                if period.definition.dates.contains(run.read.cutoff),
                    let suggested = NativeCashBudgetProposalInput.ifAvailable(
                        currency: currency, read: read, cutoff: run.read.cutoff,
                        timeZoneIdentifier: TimeZone.current.identifier
                    ), !suggested.lines.isEmpty
                {
                    Button("Distribute available money") { proposal = suggested }.disabled(!ledger.canSave)
                }
                ForEach(available, id: \.id) { entry in
                    LabeledContent {
                        LumenMoneyText(money: run.outstanding[entry.id], size: .row)
                    } label: {
                        Text(entry.metadata.createdAt, format: .dateTime.month().day().hour().minute())
                    }
                    if entry.assignment.protected { Label("Protected", systemImage: "lock") }
                    Group {
                        Button("Use money set aside") { begin(.consume, entry) }.disabled(!run.isComplete)
                        Button("Free up money set aside") { begin(.release, entry) }
                            .disabled(!run.isComplete && !entry.assignment.protected)
                        if !destinations.isEmpty {
                            Button("Move money set aside") { begin(.move, entry) }.disabled(!run.isComplete)
                        }
                    }.disabled(!ledger.canSave)
                }
            }
        } header: {
            Text("Money set aside")
        }
    }

    private var incomplete: LocalizedStringKey {
        let currencies = Set(
            run.gaps.compactMap { gap -> String? in
                if case .conversion(let pair) = gap { pair.source.code } else { nil }
            }
        ).sorted().formatted(.list(type: .and, width: .narrow).locale(locale))
        if !currencies.isEmpty {
            return """
                You can’t set aside, use or move money while you have money or set-aside amounts in \
                \(currencies). This budget counts \(currency.code) only.
                """
        }
        let ineligible = run.gaps.contains { if case .ineligibleSource = $0 { true } else { false } }
        return ineligible
            ? """
            You can’t set aside, use or move money. An account with money set aside is archived or not part of \
            your available money.
            """
            : "You can’t set aside, use or move money. Check the opening balances of your accounts."
    }

    private func begin(_ choice: Action, _ item: FundingAllocation? = nil) {
        allocation = item
        amount = item.flatMap { run.outstanding[$0.id] }.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
        action = choice
        issue = nil
        confirmed = false
        preview = nil
        destination = nil
        expense = nil
        source = .pool
    }

    private var requiresConfirmation: Bool {
        (action == .release || action == .move) && allocation?.assignment.protected == true
    }

    @ViewBuilder private func editor(_ choice: Action) -> some View {
        Group {
            Text(LocalizedStringKey(choice.rawValue)).font(Font.allo(.body, weight: .medium))
            TextField("Amount", text: $amount).accessibilityIdentifier("cashAmount")
            switch choice {
            case .reserve: sourcePicker
            case .move: destinationPicker
            case .consume: expensePicker
            case .release: Text("The account balances will stay the same.")
            }
            if requiresConfirmation { Toggle("Confirm freeing up protected money", isOn: $confirmed) }
        }.disabled(review != nil)
        if let review {
            if let preview { effects(preview) }
            MacPlanConfirmation(
                ledger: ledger, read: read, command: review,
                back: {
                    self.review = nil; preview = nil
                }, finish: { action = nil })
        } else {
            if let issue { issue }
            HStack {
                Button("Cancel") { action = nil }
                Button("Review changes") { prepare(choice) }
                    .disabled(!ledger.canSave || (requiresConfirmation && !confirmed))
            }
        }
    }

}

extension MacBudgetCash {
    private var sourcePicker: some View {
        let names = MacJournalNames(read.ledger)
        return Picker("Source", selection: $source) {
            Text("Available money").tag(FundingSource.pool)
            ForEach(MacGoalTerms.sources(in: read.ledger, currency: currency), id: \.id) { unit in
                Text(verbatim: names.accounts[unit.id] ?? unit.currency.code)
                    .tag(FundingSource.accountUnit(.init(spaceID: read.basis.spaceID, id: unit.id)))
            }
        }
    }

    private var destinationPicker: some View {
        Picker("Destination", selection: $destination) {
            Text("Choose a period").tag(EntityID<BudgetPeriod>?.none)
            ForEach(destinations, id: \.plan.budget.id) { item in
                let eligible = item.plan.periods.filter { $0.id != period.id && $0.metadata.state.isActive }
                ForEach(eligible, id: \.id) { target in
                    HStack {
                        Text(verbatim: item.plan.budget.definition.name)
                        MacFinancialDateText(day: target.definition.dates.start)
                    }.tag(Optional(target.id))
                }
            }
        }
    }

    private var expenses: [Actual] {
        let purposes: [ComponentPurpose] = [.expense, .fee, .interest]
        var items: [Actual] = []
        for event in read.ledger.events
        where event.metadata.state.isActive && !event.content.annotations.excludedFromReports {
            let date = event.dates.financialDate
            guard period.definition.dates.contains(date), date <= run.read.cutoff else { continue }
            for component in event.components
            where component.metadata.state.isActive && purposes.contains(component.purpose) {
                guard component.amount.currency == currency,
                    event.content.classifications.contains(where: {
                        $0.component.id == component.id && $0.category?.id == budget.category.id
                            && $0.metadata.state.hasFinancialEffect
                    })
                else { continue }
                items.append(.init(event: event, component: component))
            }
        }
        return items
    }

    @ViewBuilder private var expensePicker: some View {
        let items = expenses
        if items.isEmpty {
            Text("No matching records")
        } else {
            Picker("Expense", selection: $expense) {
                Text("Choose a record").tag(EntityID<EventComponent>?.none)
                ForEach(items, id: \.component.id) { item in
                    HStack {
                        MacFinancialDateText(day: item.event.dates.financialDate)
                        Text(verbatim: item.event.content.annotations.note ?? "")
                        LumenMoneyText(money: item.component.amount, size: .row)
                    }.tag(Optional(item.component.id))
                }
            }
        }
    }

    @ViewBuilder private func effects(_ value: NativeCashBudgetMovePreview) -> some View {
        LabeledContent("Source after move") { LumenMoneyText(money: value.sourceAfter, size: .row) }
        LabeledContent("Destination after move") { LumenMoneyText(money: value.destinationAfter, size: .row) }
        if let shortage = value.newShortfall {
            LabeledContent("Shortfall") { LumenMoneyText(money: shortage, size: .row) }
        }
        if value.breachesMinimumReserve { Text("This move leaves less than the “Keep at least” amount.") }
        if value.backingShortage.isPositive {
            LabeledContent("Cash shortage") { LumenMoneyText(money: value.backingShortage, size: .row) }
        }
    }

    private func prepare(_ choice: Action) {
        guard let session = ledger.session, session.financialRead?.basis == read.basis else {
            issue = Text("The book changed. Reopen the editor."); return
        }
        if let found = MacFormIssue.amount(amount, in: Text("Amount"), currency: currency, locale: locale) {
            issue = found; return
        }
        guard let money = LocalizedMoneyInput.money(amount, currency: currency, locale: locale) else {
            issue = Text("Enter an amount greater than zero in \(Text("Amount"))."); return
        }
        if choice == .move, destination == nil { issue = Text("Choose a period in Destination."); return }
        if choice == .consume, expense == nil { issue = Text("Choose a record in Expense."); return }
        prepare(choice, money: money, device: session.deviceID)
    }

    private func prepare(_ choice: Action, money: Money, device: UUID) {
        let zone = TimeZone.current.identifier
        let day = run.read.cutoff
        do {
            switch choice {
            case .reserve:
                var input = NativeCashBudgetAssignmentInput(
                    budget: budget, period: period, cutoff: day, timeZoneIdentifier: zone)
                input.source = source
                review = try NativeCashBudgetAssignmentPreparation.prepare(
                    input, amount: money, read: read,
                    deviceID: device, at: Date()
                ).command
            case .move:
                guard let allocation,
                    let target = destinations.first(where: { item in
                        item.plan.periods.contains { $0.id == destination }
                    })
                else { throw DomainValidationError.conflict }
                var input = NativeCashBudgetMoveInput(
                    budget: budget, period: period, allocation: allocation, cutoff: day, timeZoneIdentifier: zone)
                input.destinationBudget = target
                input.destinationPeriod = target.plan.periods.first { $0.id == destination }
                input.confirmedProtectedRelease = confirmed
                preview = try NativeCashBudgetMovePreparation.preview(input, amount: money, read: read)
                review = try NativeCashBudgetMovePreparation.prepare(
                    input, amount: money, read: read, deviceID: device, at: Date()
                ).command
            case .release, .consume:
                guard let allocation else { throw DomainValidationError.conflict }
                var input = NativeCashBudgetUseInput(
                    budget: budget, period: period, allocation: allocation, cutoff: day, timeZoneIdentifier: zone)
                if choice == .release {
                    input.choice = .released(confirmedProtectedRelease: confirmed)
                } else if let item = expenses.first(where: { $0.component.id == expense }) {
                    input.choice = .consumed(event: item.event, component: item.component.id)
                }
                review = try NativeCashBudgetUsePreparation.prepare(
                    input, amount: money, read: read, deviceID: device, at: Date()
                ).command
            }
            issue = nil
        } catch { issue = Text(failure(error, choice: choice)) }
    }

    private func failure(_ error: any Error, choice: Action) -> LocalizedStringKey {
        switch error as? DomainValidationError {
        case .outOfRange? where choice == .reserve:
            run.shortage.isPositive
                ? "You have already set aside more than your accounts hold."
                : "There isn’t enough available money for this amount."
        case .precisionLoss?: "Use fewer decimal places in Amount."
        case .conflict?: "The book changed. Reopen the editor."
        default: "The change could not be prepared. Reopen the editor and try again."
        }
    }
}
