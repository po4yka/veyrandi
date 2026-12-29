import Observation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

@MainActor @Observable
final class MacCapitalSelection {
    enum Kind: CaseIterable {
        case accounts, debts, holdings, noncash
        var title: LocalizedStringKey {
            switch self {
            case .accounts: "Accounts"
            case .debts: "Debts"
            case .holdings: "Investments"
            case .noncash: "Other positions"
            }
        }
    }

    enum Insight: Identifiable {
        case history, growth, assets, liabilities
        var id: Self { self }
    }

    var insight: Insight?
    var chartDate: FinancialDate?
    var range = NativeNetWorthHistory.Range.all
    var kind = Kind.accounts
    var position: UUID?
    var edit: MacCapitalEdit?
    var saved = false

    func open(_ action: MacCapitalEdit.Action, in read: FinancialEngineRead) {
        guard edit == nil, let day = MacFinancialDateText.localDay(Date()) else { return }
        saved = false
        edit = MacCapitalEdit(action: action, source: read, today: day)
    }
}

struct MacCapitalEdit: Identifiable {
    enum Action {
        case account(Account, AccountOpening)
        case debt(DebtPlan?)
        case repayment(DebtPlan)
        case change(DebtPlan, MacDebtChange.Action)
        case payoff(DebtPlan)
        case investment
        case trade(InvestmentAsset, InvestmentHoldingPlan, TradeSide)
        case reverse(InvestmentAsset, InvestmentHoldingPlan, Trade)
        case price(InvestmentAsset, PriceObservation?)
        case metadata(InvestmentAsset)
        case noncash(NoncashPosition?, NoncashValuation?)
        case archive(NoncashPosition)
    }

    let id = UUID()
    let action: Action
    let source: FinancialEngineRead
    let today: FinancialDate
}

struct MacCapitalPositions: View {
    let read: FinancialEngineRead
    let capital: NativeOverviewCapital
    @Bindable var selection: MacCapitalSelection
    let canWrite: Bool
    @Environment(\.amountsHidden) private var hidden
    @State private var sort = [KeyPathComparator(\Row.name)]

    private struct Row: Identifiable {
        let id: UUID
        let name: String
        let source: NativeOverviewPosition?
        let caption: LocalizedStringKey
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if selection.saved {
                    Label("Saved", systemImage: "checkmark.circle").foregroundStyle(.secondary)
                }
                Spacer()
                Group {
                    switch selection.kind {
                    case .accounts: EmptyView()
                    case .debts:
                        Button("New debt", systemImage: "plus") { selection.open(.debt(nil), in: read) }
                    case .holdings:
                        Button("New investment", systemImage: "plus") { selection.open(.investment, in: read) }
                    case .noncash:
                        Button("New asset") { selection.open(.noncash(nil, nil), in: read) }
                    }
                }.disabled(!canWrite || hidden)
            }
            if hidden {
                ContentUnavailableView("Amounts hidden", systemImage: "eye.slash")
            } else {
                Table(rows.sorted(using: sort), selection: $selection.position, sortOrder: $sort) {
                    TableColumn("Name", value: \.name)
                    TableColumn("Type") { row in Text(row.caption) }
                    TableColumn("Value") { row in
                        LumenMoneyText(
                            money: row.source?.amount, size: .row, estimated: row.source?.isEstimated == true
                        )
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .scrollContentBackground(.hidden)
                .alternatingRowBackgrounds(.disabled)
                .overlay {
                    if rows.isEmpty, let empty { ContentUnavailableView(empty, systemImage: "tray") }
                }
                .macCard(padding: 8)
            }
        }
    }

    private var empty: LocalizedStringKey? {
        switch selection.kind {
        case .accounts: nil
        case .debts: "No debts"
        case .holdings: "No investments"
        case .noncash: "No other positions"
        }
    }

    private var rows: [Row] {
        let owners = read.ledger.capital
        let values = capital.assets + capital.liabilities
        switch selection.kind {
        case .accounts: return []
        case .debts:
            return owners.debts.map { plan in
                let debt = plan.debt
                return Row(
                    id: debt.id.rawValue, name: debt.definition.name,
                    source: values.first { $0.debtID == debt.id },
                    caption: debt.definition.direction == .owed ? "Money I owe" : "Owed to me")
            }
        case .holdings:
            return owners.holdings.compactMap { holding in
                let position = holding.position
                guard let asset = owners.assets.first(where: { $0.asset.id == position.asset.id }) else { return nil }
                return Row(
                    id: position.id.rawValue, name: asset.asset.definition.name,
                    source: values.first { $0.holdingID == position.id },
                    caption: MacInvestmentForm.title(asset.asset.definition.kind))
            }
        case .noncash:
            return owners.noncash.map { item in
                Row(
                    id: item.id.rawValue, name: item.definition.name,
                    source: values.first { $0.noncashID == item.id },
                    caption: item.metadata.state.isActive ? "Asset" : "Archived")
            }
        }
    }
}

struct MacPositionInspector: View {
    let read: FinancialEngineRead
    let selection: MacCapitalSelection
    let ledger: MacLedger
    @Environment(\.amountsHidden) private var hidden

    var body: some View {
        let owners = read.ledger.capital
        if hidden {
            ContentUnavailableView("Amounts hidden", systemImage: "eye.slash")
        } else if let id = selection.position, let today = MacFinancialDateText.localDay(Date()) {
            MacInspectorContent {
                switch selection.kind {
                case .accounts: EmptyView()
                case .debts:
                    if let plan = owners.debts.first(where: { $0.debt.id.rawValue == id }) {
                        MacDebtDetail(
                            read: read, plan: plan, today: today, selection: selection, canWrite: ledger.canSave)
                    }
                case .holdings:
                    if let holding = owners.holdings.first(where: { $0.position.id.rawValue == id }),
                        let asset = owners.assets.first(where: { $0.asset.id == holding.position.asset.id })
                    {
                        MacHoldingDetail(
                            ledger: ledger, read: read, asset: asset, holding: holding, selection: selection)
                    }
                case .noncash:
                    if let item = owners.noncash.first(where: { $0.id.rawValue == id }) {
                        noncash(item)
                    }
                }
            }
        }
    }

    @ViewBuilder private func noncash(_ item: NoncashPosition) -> some View {
        let data = item.definition
        Section {
            Text(verbatim: data.name).font(Font.allo(.body, weight: .medium))
            if let note = data.note { Text(verbatim: note) }
            if item.metadata.state.isActive {
                Button("Edit or add valuation") { selection.open(.noncash(item, nil), in: read) }
                    .disabled(!ledger.canSave)
                Button("Archive") { selection.open(.archive(item), in: read) }.disabled(!ledger.canSave)
            } else {
                Text("Archived")
            }
        }
        VStack(alignment: .leading, spacing: 12) {
            Text("Valuations").font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
            ForEach(item.valuations.sorted { $0.date > $1.date }) { value in
                LabeledContent {
                    LumenMoneyText(money: value.value, size: .row)
                } label: {
                    MacFinancialDateText(day: value.date)
                }
                Text(verbatim: value.source).foregroundStyle(.secondary)
                if item.metadata.state.isActive {
                    Button("Correct valuation") { selection.open(.noncash(item, value), in: read) }
                        .disabled(!ledger.canSave)
                }
            }
        }
    }
}
