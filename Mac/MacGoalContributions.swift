import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacGoalContributions: View {
    let goal: NativeGoalSource
    let ledger: MacLedger
    let read: FinancialEngineRead
    @Environment(\.amountsHidden) private var hidden
    @State private var intent: Intent?

    private enum Intent {
        case assign(NativeGoalContributions.Suggestion?)
        case release(NativeGoalContributions.Entry, Bool)
    }

    var body: some View {
        if !hidden, let day = MacFinancialDateText.localDay(Date()),
            let currency = goal.target.definition.target?.currency
        {
            if let intent {
                switch intent {
                case .assign(let suggestion):
                    MacGoalFunding(
                        ledger: ledger, read: read, goal: goal, currency: currency, day: day,
                        suggestion: suggestion, release: nil, reversing: false
                    ) { self.intent = nil }
                case .release(let entry, let reverse):
                    MacGoalFunding(
                        ledger: ledger, read: read, goal: goal, currency: currency, day: day,
                        suggestion: nil, release: entry, reversing: reverse
                    ) { self.intent = nil }
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Contributions").font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
                    if let suggestion = NativeGoalContributions.suggestion(for: goal, in: read.ledger, today: day) {
                        LabeledContent("Monthly contribution") { LumenMoneyText(money: suggestion.amount, size: .row) }
                        Button("Use monthly contribution") { intent = .assign(suggestion) }.disabled(!ledger.canSave)
                    }
                    Button("Add contribution") { intent = .assign(nil) }.disabled(!ledger.canSave)
                }
                ForEach(NativeGoalContributions.history(of: goal, in: read.ledger)) { item in
                    history(item)
                }
            }
        }
    }

    private func history(_ item: NativeGoalContributions.Entry) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(item.allocation.metadata.createdAt, format: .dateTime.day().month().year()).font(
                Font.allo(.body, weight: .medium)
            )
            .accessibilityAddTraits(.isHeader)
            LabeledContent("Contribution") {
                LumenMoneyText(money: item.allocation.assignment.money, size: .row).accessibilityIdentifier(
                    "goalContribution")
            }
            if item.allocation.assignment.protected { Label("Protected", systemImage: "lock") }
            ForEach(item.releases, id: \.id) { use in
                LabeledContent("Released") { LumenMoneyText(money: use.money, size: .row) }
                if let reason = use.reason { Text(verbatim: reason) }
            }
            if item.isReversed { Text("Reversed") }
            if item.remaining.isPositive {
                LabeledContent("Remaining") { LumenMoneyText(money: item.remaining, size: .row) }
                Button("Release money") { intent = .release(item, false) }.disabled(!ledger.canSave)
                Button("Reverse contribution") { intent = .release(item, true) }.disabled(!ledger.canSave)
            }
        }
    }
}

private struct MacGoalFunding: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let goal: NativeGoalSource
    let currency: Currency
    let day: FinancialDate
    let suggestion: NativeGoalContributions.Suggestion?
    let release: NativeGoalContributions.Entry?
    let reversing: Bool
    let finish: () -> Void
    @Environment(\.locale) private var locale
    @State private var amount = ""
    @State private var source = FundingSource.pool
    @State private var protected = false
    @State private var transfer: EntityID<AccountUnit>?
    @State private var reason = ""
    @State private var confirmed = false
    @State private var review: LedgerCommand?
    @State private var loaded = false
    @State private var issue: Text?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
            Group {
                LabeledContent("Currency", value: currency.code)
                TextField("Amount", text: $amount).disabled(reversing).accessibilityIdentifier("contributionAmount")
                if let release {
                    if reversing { TextField("Reason", text: $reason, axis: .vertical) }
                    if release.allocation.assignment.protected {
                        Toggle("Confirm release of protected money", isOn: $confirmed)
                    }
                    Text("Releasing this money does not reverse a bank transfer.")
                } else {
                    sources
                }
            }.disabled(review != nil)
            if let issue { issue }
            if let review {
                MacPlanConfirmation(
                    ledger: ledger, read: read, command: review,
                    back: { self.review = nil }, finish: finish)
            } else {
                HStack {
                    Button("Cancel", action: finish)
                    Button("Review changes") { prepare() }
                        .disabled(!ledger.canSave || (release?.allocation.assignment.protected == true && !confirmed))
                }
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            if let value = suggestion?.amount ?? release?.remaining {
                amount = LocalizedMoneyInput.text(value, locale: locale)
            }
        }
    }

    private var title: LocalizedStringKey {
        if reversing { return "Reverse contribution" }
        return release == nil ? "Add contribution" : "Release money"
    }

    @ViewBuilder private var sources: some View {
        let units = MacGoalTerms.sources(in: read.ledger, currency: currency)
        let names = MacJournalNames(read.ledger)
        Picker("Source", selection: $source) {
            Text("Available cash").tag(FundingSource.pool)
            ForEach(units, id: \.id) { unit in
                Text(verbatim: names.accounts[unit.id] ?? unit.currency.code)
                    .tag(FundingSource.accountUnit(.init(spaceID: read.basis.spaceID, id: unit.id)))
            }
        }.onChange(of: source) { transfer = nil }
        if let linked = goal.goal.account, source == .accountUnit(linked) {
            Picker("Transfer from", selection: $transfer) {
                Text("No transfer").tag(EntityID<AccountUnit>?.none)
                ForEach(units.filter { $0.id != linked.id }, id: \.id) { unit in
                    Text(verbatim: names.accounts[unit.id] ?? unit.currency.code).tag(Optional(unit.id))
                }
            }
        }
        Toggle("Protect contribution", isOn: $protected)
        if transfer == nil {
            Text("The account balances will stay the same.")
        } else {
            Text("Saving will also record the transfer to the linked account.")
        }
    }

    private func prepare() {
        guard let session = ledger.session, session.financialRead?.basis == read.basis else {
            issue = Text("The book changed. Reopen the editor."); return
        }
        if let found = MacFormIssue.amount(amount, in: Text("Amount"), currency: currency, locale: locale) {
            issue = found; return
        }
        do {
            let money = try LocalizedMoneyInput.parse(amount, currency: currency, locale: locale)
            let now = Date()
            if let release {
                var input = NativeGoalReleaseInput(
                    goal: goal, allocation: release.id, cutoff: day,
                    timeZoneIdentifier: TimeZone.current.identifier)
                input.confirmed = confirmed
                input.reason = reason
                review = try NativeGoalReleasePreparation.prepare(
                    input, amount: reversing ? nil : money,
                    read: read, deviceID: session.deviceID, at: now
                ).command
            } else {
                var input = NativeGoalAssignmentInput(
                    goal: goal, cutoff: day, timeZoneIdentifier: TimeZone.current.identifier)
                input.source = source
                input.protected = protected
                input.period = suggestion?.month
                input.transferFrom = transfer
                review = try NativeGoalAssignmentPreparation.prepare(
                    input, amount: money, read: read, deviceID: session.deviceID, at: now
                ).command
            }
            issue = nil
        } catch DomainValidationError.outOfRange {
            issue =
                release == nil
                ? Text("There isn’t enough available cash for this amount.")
                : Text("Enter an amount that is not more than the money left.")
        } catch { issue = MacFormIssue.failure(error) }
    }
}

struct MacPlanConfirmation: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let command: LedgerCommand
    let back: () -> Void
    let finish: () -> Void
    @State private var failed = false
    @State private var saving = false

    var body: some View {
        if read.basis != ledger.read?.basis {
            Text("The book changed. Reopen the editor.")
        } else if failed {
            Text("Could not save. Check the book and try again.")
        }
        HStack {
            Button("Back", action: back).disabled(saving)
            Spacer()
            Button("Save") {
                saving = true
                Task {
                    defer { saving = false }
                    failed = !(await ledger.apply(in: read) { _, _ in command })
                    if !failed { finish() }
                }
            }.buttonStyle(.borderedProminent)
                .disabled(saving || !ledger.canSave || ledger.read?.basis != read.basis)
        }
    }
}
