import Foundation

struct CostBasisHistoryState {
    let records: CostBasisRecords
    let cutoff: FinancialDate
    var inventory: CostBasisInventory
    var realized: [ScopedReference<Trade>: CostBasisDisposal] = [:]
    var gaps: [String] = []
    /// The effective records, grouped once so that each date and trade reads only its own records.
    private let actionsByDate: [FinancialDate: [CorporateAction]]
    private let tradesByDate: [FinancialDate: [Trade]]
    private let openingLotsByDate: [FinancialDate: [CostLot]]
    private let lotsByTrade: [EntityID<Trade>: [CostLot]]
    private let disposalsByTrade: [EntityID<Trade>: [LotDisposal]]

    init(records: CostBasisRecords, cutoff: FinancialDate, defaultCurrency: Currency) throws {
        self.records = records
        self.cutoff = cutoff
        var opening: [FinancialDate: [CostLot]] = [:]
        var acquired: [EntityID<Trade>: [CostLot]] = [:]
        // A lot that a correction adds enters the inventory through its reviewed adjustment, not as an opening lot.
        let addedByCorrection = Set(records.corporateLots.compactMap(\.addedLot))
        for lot in records.lots where lot.metadata.state.hasFinancialEffect && !addedByCorrection.contains(lot.id) {
            if let trade = records.acquisitionTrades[lot.id] {
                acquired[trade.id, default: []].append(lot)
            } else {
                opening[lot.basis.acquired, default: []].append(lot)
            }
        }
        openingLotsByDate = opening
        lotsByTrade = acquired
        actionsByDate = Dictionary(
            grouping: records.actions.filter(\.metadata.state.hasFinancialEffect), by: \.date)
        tradesByDate = Dictionary(
            grouping: records.trades.filter(\.metadata.state.hasFinancialEffect), by: { $0.terms.date })
        disposalsByTrade = Dictionary(
            grouping: records.disposals.filter(\.metadata.state.hasFinancialEffect), by: { $0.trade.id })
        let currency = try Self.currency(records) ?? defaultCurrency
        inventory = try CostBasisInventory(
            position: ScopedReference(
                spaceID: records.position.metadata.spaceID,
                id: records.position.id), currency: currency, lots: [])
    }
    /// The one currency that effective lots, effective trades and the position cost state, whatever their order.
    private static func currency(_ records: CostBasisRecords) throws -> Currency? {
        var currencies = Set(
            records.lots.filter(\.metadata.state.hasFinancialEffect).compactMap { $0.basis.cost?.currency })
        currencies.formUnion(
            records.trades.filter(\.metadata.state.hasFinancialEffect).map { $0.terms.gross.currency })
        if let cost = records.position.basis.cost { currencies.insert(cost.currency) }
        guard currencies.count <= 1 else { throw DomainValidationError.currencyMismatch }
        return currencies.first
    }

    var value: CostBasisHistory {
        CostBasisHistory(asOf: cutoff, records: records, inventory: inventory, realized: realized)
    }

    mutating func run() throws {
        let sourceDates =
            records.trades.map { $0.terms.date } + records.actions.map(\.date)
            + records.lots.map { $0.basis.acquired } + [records.position.basis.asOf, cutoff]
        for date in Set(sourceDates).sorted() where date <= cutoff {
            let actions = (actionsByDate[date] ?? []).sorted {
                $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
            }
            for action in actions { try apply(action) }
            try append(openingLotsByDate[date] ?? [])
            // The grouping keeps the stored order of the trades, which is the order of their acceptance.
            let trades = (tradesByDate[date] ?? []).enumerated()
                .sorted { Self.sameDayOrder($0, $1) }.map(\.element)
            for trade in trades {
                if trade.terms.side == .buy { try acquire(trade) } else { try dispose(trade) }
            }
            if date == records.position.basis.asOf {
                let quantity = try inventory.lots.reduce(ExactDecimal.zero) { try $0.adding($1.quantity) }
                guard quantity == records.position.basis.quantity else {
                    throw DomainValidationError.invalidValue("opening lot quantity")
                }
                try requireOpeningCost()
            }
        }
        if inventory.lots.contains(where: { $0.quantity.isPositive && $0.cost == nil }) {
            gaps.append("unknown retained cost basis")
        }
    }
    /// At the anchor the known lot costs must equal the position cost, or stay within it when a lot cost is unknown.
    private func requireOpeningCost() throws {
        let held = inventory.lots.filter { $0.quantity.isPositive }
        guard let positionCost = records.position.basis.cost, !held.isEmpty else { return }
        var known = ExactRational.zero
        var complete = true
        for lot in held {
            if let cost = lot.cost { known = try known.adding(cost.value) } else { complete = false }
        }
        let order = try known.compared(to: MoneyCalculations.quantity(positionCost).value)
        guard complete ? order == .orderedSame : order != .orderedDescending else {
            throw DomainValidationError.invalidValue("opening lot cost")
        }
    }

    /// Buys come before sells inside one date, so a sell may draw from a same-day buy. Trades of one side apply in
    /// the order of their creation time and then in their stored order, because acceptance allocates a sell
    /// against what the sells before it left. Both keys follow acceptance, so no record ID decides the order.
    private static func sameDayOrder(
        _ first: (offset: Int, element: Trade), _ second: (offset: Int, element: Trade)
    ) -> Bool {
        let (left, right) = (first.element, second.element)
        if left.terms.side != right.terms.side { return left.terms.side == .buy }
        if left.metadata.createdAt != right.metadata.createdAt {
            return left.metadata.createdAt < right.metadata.createdAt
        }
        return first.offset < second.offset
    }
    private mutating func acquire(_ trade: Trade) throws {
        try append(lotsByTrade[trade.id] ?? [])
    }
    private mutating func append(_ lots: [CostLot]) throws {
        let acquired = try CostBasisEngine.inventory(
            position: inventory.position, currency: inventory.currency, lots: lots)
        try settle(lots: inventory.lots + acquired.lots)
    }
    /// The running inventory keeps open lots only. A closed lot never takes part in a later disposal, and the
    /// calculation context already captures every input record of the history, so the inventory carries no inputs.
    private mutating func settle(lots: [CostInventoryLot]) throws {
        inventory = try CostBasisInventory(
            position: inventory.position, currency: inventory.currency, lots: lots.filter { $0.quantity.isPositive })
    }
    /// The actual disposal rows of a trade, summed per lot in first-seen order.
    private func actualAllocations(of trade: Trade) throws -> [SpecificLotQuantity] {
        var allocations: [SpecificLotQuantity] = []
        for row in disposalsByTrade[trade.id] ?? [] {
            if let index = allocations.firstIndex(where: { $0.lot == row.lot }) {
                allocations[index] = try SpecificLotQuantity(
                    lot: row.lot, quantity: allocations[index].quantity.adding(row.quantity))
            } else {
                allocations.append(try SpecificLotQuantity(lot: row.lot, quantity: row.quantity))
            }
        }
        return allocations
    }
    private mutating func dispose(_ trade: Trade) throws {
        let actualAllocations = try actualAllocations(of: trade)
        let policy = records.position.basis.costPolicy
        let value = try CostBasisEngine.dispose(
            trade, inventory: inventory, policy: policy,
            selected: policy == .selectedLots ? actualAllocations : [])
        if !actualAllocations.isEmpty, policy != .selectedLots, Set(actualAllocations) != Set(value.allocations) {
            throw DomainValidationError.invalidValue("actual lot allocation disagrees with selected policy")
        }
        try settle(lots: value.inventory.lots)
        realized[ScopedReference(spaceID: trade.metadata.spaceID, id: trade.id)] = value
        if value.disposedBasis == nil { gaps.append("unknown realized gain") }
    }
    private mutating func apply(_ action: CorporateAction) throws {
        guard action.applies(to: inventory.position) else { return }
        switch action.kind {
        case .split(let ratio): inventory = try CostBasisEngine.split(inventory, ratio: ratio)
        case .distribution, .positionDistribution: break
        case .conversion:
            // Without a held quantity there is nothing to convert. The conversion still moves the asset chain, which
            // the validation follows.
            if inventory.lots.contains(where: \.quantity.isPositive) { try adjustedLots(action) }
        case .quantityAdjustment:
            // An adjustment with a reviewed lot selection applies even to an empty inventory, so the review decides
            // whether the quantity may change. An unreviewed one has nothing to adjust before any lot exists.
            let reviewed = records.corporateLots.contains { $0.action.id == action.id }
            if reviewed || inventory.lots.contains(where: \.quantity.isPositive) { try adjustedLots(action) }
        }
    }

    private mutating func adjustedLots(_ action: CorporateAction) throws {
        guard let adjustment = records.corporateLots.first(where: { $0.action.id == action.id }) else {
            throw DomainValidationError.missingReference("reviewed corporate lot basis")
        }
        try settle(lots: CostBasisEngine.corporateAction(inventory, action: action, adjustment: adjustment).lots)
    }
}
