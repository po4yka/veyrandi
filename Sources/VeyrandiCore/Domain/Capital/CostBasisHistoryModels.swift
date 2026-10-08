public struct TradeCashSelection: Hashable, Sendable {
    public let trade: ScopedReference<Trade>
    public let components: [ScopedReference<EventComponent>]
    public init(trade: ScopedReference<Trade>, components: [ScopedReference<EventComponent>]) throws {
        try PlanningValidation.unique(components)
        for component in components { try component.require(spaceID: trade.spaceID) }
        self.trade = trade
        self.components = components
    }
}
public struct CostBasisRecords: Hashable, Sendable {
    public let position: AssetPosition
    /// The asset of the lots when they were acquired, which is the start of the conversion chain.
    /// Every effective action up to the cutoff must belong to the asset the chain has reached on its date.
    public var initialAsset: ScopedReference<Asset>
    public let lots: [CostLot]
    public let trades: [Trade]
    public let disposals: [LotDisposal]
    public let events: [LedgerEvent]
    public let actions: [CorporateAction]
    public let acquisitionTrades: [EntityID<CostLot>: ScopedReference<Trade>]
    public let cashSelections: [TradeCashSelection]
    public let corporateLots: [CorporateLotAdjustment]
    /// The account units of the cash movements of trade events, used when the position states an account.
    public let accountUnits: [AccountUnit]
    public init(
        position: AssetPosition, lots: [CostLot] = [], trades: [Trade] = [],
        disposals: [LotDisposal] = [], events: [LedgerEvent] = [], accountUnits: [AccountUnit] = []
    ) {
        self.position = position
        initialAsset = position.asset
        self.lots = lots
        self.trades = trades
        self.disposals = disposals
        self.events = events
        self.accountUnits = accountUnits
        actions = []
        acquisitionTrades = [:]
        cashSelections = []
        corporateLots = []
    }
    public init(
        base: Self, actions: [CorporateAction],
        acquisitionTrades: [EntityID<CostLot>: ScopedReference<Trade>],
        cashSelections: [TradeCashSelection] = [], corporateLots: [CorporateLotAdjustment] = []
    ) {
        position = base.position
        initialAsset = base.initialAsset
        lots = base.lots
        trades = base.trades
        disposals = base.disposals
        events = base.events
        accountUnits = base.accountUnits
        self.actions = actions
        self.acquisitionTrades = acquisitionTrades
        self.cashSelections = cashSelections
        self.corporateLots = corporateLots
    }
}
public struct CostBasisHistory: Hashable, Sendable {
    public let asOf: FinancialDate
    public let records: CostBasisRecords
    public let inventory: CostBasisInventory
    public let realized: [ScopedReference<Trade>: CostBasisDisposal]
}

public struct CostBasisCalculationRequest: Hashable, Sendable {
    public let trade: Trade
    public let inventory: CostBasisInventory
    public let policy: CostBasisPolicy
    public let selected: [SpecificLotQuantity]
    public init(
        trade: Trade, inventory: CostBasisInventory, policy: CostBasisPolicy,
        selected: [SpecificLotQuantity] = []
    ) {
        self.trade = trade
        self.inventory = inventory
        self.policy = policy
        self.selected = selected
    }
}
