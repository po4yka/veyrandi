struct CostBasisHistoryState {
    let records: CostBasisRecords
    let cutoff: FinancialDate
    var asset: ScopedReference<Asset>
    var inventory: CostBasisInventory
    var realized: [ScopedReference<Trade>: CostBasisDisposal] = [:]
    var gaps: [String] = []

    init(records: CostBasisRecords, cutoff: FinancialDate, defaultCurrency: Currency) throws {
        self.records = records
        self.cutoff = cutoff
        asset = records.initialAsset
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
            let actions = records.actions.filter { $0.metadata.state.hasFinancialEffect && $0.date == date }
                .sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
            for action in actions { try apply(action) }
            let opening = records.lots.filter {
                $0.metadata.state.hasFinancialEffect && $0.basis.acquired == date
                    && records.acquisitionTrades[$0.id] == nil
            }
            try append(opening)
            let trades = records.trades.filter { $0.metadata.state.hasFinancialEffect && $0.terms.date == date }
                .sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
            for trade in trades {
                if trade.terms.side == .buy { try acquire(trade) } else { try dispose(trade) }
            }
            if date == records.position.basis.asOf {
                let quantity = try inventory.lots.reduce(ExactDecimal.zero) { try $0.adding($1.quantity) }
                guard quantity == records.position.basis.quantity else {
                    throw DomainValidationError.invalidValue("opening lot quantity")
                }
            }
        }
        if inventory.lots.contains(where: { $0.quantity.isPositive && $0.cost == nil }) {
            gaps.append("unknown retained cost basis")
        }
    }
    private mutating func acquire(_ trade: Trade) throws {
        let lots = records.lots.filter {
            $0.metadata.state.hasFinancialEffect && records.acquisitionTrades[$0.id]?.id == trade.id
        }
        try append(lots)
    }
    private mutating func append(_ lots: [CostLot]) throws {
        let acquired = try CostBasisEngine.inventory(
            position: inventory.position, currency: inventory.currency, lots: lots)
        inventory = try CostBasisInventory(
            position: inventory.position, currency: inventory.currency,
            lots: inventory.lots + acquired.lots, inputs: inventory.inputs + acquired.inputs)
    }
    private mutating func dispose(_ trade: Trade) throws {
        let actualAllocations = try records.disposals.filter {
            $0.metadata.state.hasFinancialEffect && $0.trade.id == trade.id
        }.map { try SpecificLotQuantity(lot: $0.lot, quantity: $0.quantity) }
        let policy = records.position.basis.costPolicy
        let value = try CostBasisEngine.dispose(
            trade, inventory: inventory, policy: policy,
            selected: policy == .selectedLots ? actualAllocations : [])
        if !actualAllocations.isEmpty, policy != .selectedLots, Set(actualAllocations) != Set(value.allocations) {
            throw DomainValidationError.invalidValue("actual lot allocation disagrees with selected policy")
        }
        inventory = value.inventory
        realized[ScopedReference(spaceID: trade.metadata.spaceID, id: trade.id)] = value
        if value.disposedBasis == nil { gaps.append("unknown realized gain") }
    }
    private mutating func apply(_ action: CorporateAction) throws {
        guard action.asset == asset, action.applies(to: inventory.position) else { return }
        switch action.kind {
        case .split(let ratio): inventory = try CostBasisEngine.split(inventory, ratio: ratio)
        case .distribution: break
        case .conversion(let target, _):
            try adjustedLots(action)
            asset = target
        case .quantityAdjustment: try adjustedLots(action)
        }
    }

    private mutating func adjustedLots(_ action: CorporateAction) throws {
        guard let adjustment = records.corporateLots.first(where: { $0.action.id == action.id }) else {
            throw DomainValidationError.missingReference("reviewed corporate lot basis")
        }
        inventory = try CostBasisEngine.corporateAction(inventory, action: action, adjustment: adjustment)
    }
}
