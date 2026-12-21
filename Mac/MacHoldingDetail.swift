import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacHoldingDetail: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let asset: InvestmentAsset
    let holding: InvestmentHoldingPlan
    let selection: MacCapitalSelection
    @Environment(\.locale) private var locale
    @State private var failed = false

    var body: some View {
        let data = asset.asset.definition
        Section {
            Text(verbatim: data.name).font(Font.allo(.body, weight: .medium))
            if let symbol = data.symbol { Text(verbatim: symbol) }
            if let day = MacFinancialDateText.localDay(Date()),
                let current = NativeInvestmentCalculation.value(
                    holding, read: read, cutoff: day, at: Date())?.holding.value
            {
                LabeledContent("Position quantity", value: current.quantity.macQuantity(locale) + " " + data.unitName)
            } else {
                Text("Some values are unavailable.")
            }
            LabeledContent(
                "Ownership percent",
                value: (holding.position.basis.ownership.decimalValue * 100)
                    .formatted(.number.locale(locale).precision(.fractionLength(0...128))))
            Toggle("Include in net worth", isOn: Binding(get: { holding.position.includedInNetWorth }, set: include))
            Button("Edit investment") { selection.open(.metadata(asset), in: read) }
            HStack {
                Button("Buy") { selection.open(.trade(asset, holding, .buy), in: read) }
                Button("Sell") { selection.open(.trade(asset, holding, .sell), in: read) }
            }
        }.disabled(!ledger.canSave || !holding.position.metadata.state.isActive)
        if failed { Text("Could not save. Check the book and try again.") }
        Section("Prices") {
            Button("Add price") { selection.open(.price(asset, nil), in: read) }
            ForEach(asset.quotes.sorted { $0.basis.financialDate > $1.basis.financialDate }, id: \.id) { quote in
                LabeledContent {
                    LumenMoneyText(money: quote.basis.unitPrice, size: .row)
                } label: {
                    MacFinancialDateText(day: quote.basis.financialDate)
                }
                if quote.id == asset.selectedQuote?.id {
                    Label("Selected price", systemImage: "checkmark")
                } else if quote.metadata.state.hasFinancialEffect {
                    Button("Use this price") { select(quote) }
                }
                if quote.basis.origin == .manual && quote.metadata.state.isActive {
                    Button("Edit price") { selection.open(.price(asset, quote), in: read) }
                }
            }
        }.disabled(!ledger.canSave || !asset.asset.metadata.state.isActive)
        trades
    }

    @ViewBuilder private var trades: some View {
        if !holding.records.trades.isEmpty {
            Section("Trade history") {
                ForEach(holding.records.trades.sorted { $0.terms.date > $1.terms.date }, id: \.id) { trade in
                    MacTradeSummary(trade: trade)
                    if trade.metadata.state.hasFinancialEffect {
                        Button("Reverse trade") { selection.open(.reverse(asset, holding, trade), in: read) }
                            .disabled(!ledger.canSave || !holding.position.metadata.state.isActive)
                    } else {
                        Text("Reversed")
                    }
                }
            }
        }
    }

    private func include(_ next: Bool) {
        Task {
            failed =
                !(await ledger.apply(in: read) { device, now in
                    try NativeHoldingInclusionPreparation.prepare(
                        position: holding.position.id, included: next, read: read,
                        deviceID: device, operationID: UUID(), at: now
                    ).command
                })
        }
    }

    private func select(_ quote: PriceObservation) {
        Task {
            failed =
                !(await ledger.apply(in: read) { device, now in
                    try NativeQuoteSelectionPreparation.prepare(
                        asset: asset.asset.id, quote: quote.id, read: read,
                        deviceID: device, operationID: UUID(), at: now
                    ).command
                })
        }
    }
}

struct MacTradeSummary: View {
    let trade: Trade
    @Environment(\.locale) private var locale

    var body: some View {
        LabeledContent {
            MacFinancialDateText(day: trade.terms.date)
        } label: {
            Text(trade.terms.side == .buy ? LocalizedStringKey("Buy") : "Sell")
        }
        LabeledContent("Quantity", value: trade.terms.quantity.macQuantity(locale))
        LabeledContent("Gross amount") { LumenMoneyText(money: trade.terms.gross, size: .row) }
        LabeledContent("Fee") { LumenMoneyText(money: trade.terms.fees, size: .row) }
    }
}
