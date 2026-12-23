import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacSpendingSummary: View {
    let plans: [NativePlan]
    let read: FinancialEngineRead
    let request: MacReport.Request
    @State private var totals: NativePlanPortfolio?
    @State private var failed = false

    private struct Input: Hashable {
        let plans: [NativePlan]
        let basis: CalculationReadBasis
        let request: MacReport.Request
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let totals, !totals.plans.isEmpty {
                HStack(spacing: 16) {
                    field("Estimated cost", totals.estimated)
                    field("Paid", totals.paid)
                    field("Money set aside", totals.assigned)
                    field("Still to pay", totals.stillToPay)
                }
                if totals.partial { Text("Partial totals").font(Font.allo(.footnote)) }
            } else if failed {
                Text("Check the plan amounts and exchange rates.").foregroundStyle(.secondary)
            }
        }
        .task(id: Input(plans: plans, basis: read.basis, request: request)) {
            totals = nil
            failed = false
            do {
                let value = try await Self.calculate(plans, read: read, request: request)
                if !Task.isCancelled { totals = value }
            } catch { if !Task.isCancelled { failed = true } }
        }
    }

    private func field(_ title: LocalizedStringKey, _ amount: Money) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(Font.allo(.footnote)).foregroundStyle(.secondary)
            LumenMoneyText(money: amount, size: .row, estimated: totals?.partial == true)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    @concurrent private static func calculate(
        _ plans: [NativePlan], read: FinancialEngineRead, request: MacReport.Request
    ) async throws -> NativePlanPortfolio {
        try NativePlanAnalysis.portfolio(
            plans.filter { $0.status == .active || $0.status == .onHold },
            read: read, cutoff: request.today, rates: request.preferences.activeRates, reporting: request.currency)
    }
}

struct MacWishlist: View {
    let ledger: MacLedger
    let life: MacLife
    let read: FinancialEngineRead
    let plan: NativePlan
    let day: FinancialDate
    @State private var failed = false

    private var state: NativeWishlistState { plan.wishlist ?? .wanted }
    private var stateName: LocalizedStringKey {
        switch state {
        case .wanted: "Wanted"
        case .postponed: "Postponed"
        case .removed: "Removed"
        case .boughtWithoutRecord: "Bought, no record yet"
        case .bought(let event):
            if NativeWishlist.confirmed(event, read: read.ledger, today: day) == nil {
                "Check the linked purchase"
            } else {
                "Bought"
            }
        }
    }

    var body: some View {
        LabeledContent("Wishlist") {
            Menu {
                if state != .wanted { Button("Want to buy") { change(.wanted) } }
                if state != .postponed { Button("Postpone") { change(.postponed) } }
                if state != .removed { Button("Remove from wishlist") { change(.removed) } }
                Menu("Link a purchase") {
                    let candidates = NativeWishlist.candidates(
                        for: plan.id, in: life.book, read: read.ledger, today: day)
                    if candidates.isEmpty { Text("No matching records") }
                    ForEach(candidates) { item in
                        Button {
                            change(.bought(event: item.event))
                        } label: {
                            HStack {
                                MacFinancialDateText(day: item.day)
                                if let name = item.payee { Text(verbatim: name) }
                                LumenMoneyText(money: item.amount, size: .row)
                            }
                        }
                    }
                }
            } label: {
                Text(stateName)
            }
            .disabled(plan.archived || !ledger.canSave)
        }
        if failed { Text("Check the linked purchase") }
    }

    private func change(_ state: NativeWishlistState) {
        guard ledger.read?.basis == read.basis else { failed = true; return }
        var book = life.book
        do {
            try NativeWishlist.set(state, plan: plan.id, in: &book, read: read.ledger, at: (day, Date()))
            Task { failed = !(await ledger.saveLife(book, scope: life.scope)) }
        } catch { failed = true }
    }
}

struct MacInactivePayment: View {
    let link: NativeInactiveLink

    var body: some View {
        LabeledContent {
            LumenMoneyText(money: link.amount, size: .row)
        } label: {
            switch link.reason {
            case .removedRecord: Text("Linked record removed")
            case .aboveRecord: Text("Linked amount exceeds the record")
            case .changedRecord: Text("The source has changed since this fact was saved.")
            }
            if let day = link.recordDate { MacFinancialDateText(day: day) }
        }.accessibilityElement(children: .combine)
    }
}
