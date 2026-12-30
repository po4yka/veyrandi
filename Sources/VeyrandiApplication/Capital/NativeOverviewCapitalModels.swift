public import VeyrandiCore

public struct NativeOverviewPosition: Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case account, debt, holding, noncash }
    public enum Gap: Hashable, Sendable {
        case price
        case rate
        case notOpened
    }
    public let id: String
    public let name: String
    public let kind: Kind
    public let amount: Money?
    public let accountUnitID: EntityID<AccountUnit>?
    public let debtID: EntityID<Debt>?
    public let holdingID: EntityID<AssetPosition>?
    public var noncashID: EntityID<NoncashPosition>?
    public let share: ExactRational?
    public let compactPercent: ExactDecimal?
    public let isEstimated: Bool
    public let isConverted: Bool
    public var gap: Gap?
}

public struct NativeOverviewCapitalPoint: Hashable, Sendable {
    public let date: FinancialDate
    public let assets: Money?
    public let liabilities: Money?
    public let netWorth: Money?
    let exactNetWorth: ExactQuantity?
    public let change: Money?
    public let estimates: CapitalSnapshot.Estimates
    public let changeEstimated: Bool
    public var isSaved = false
    public var positions: [NativeOverviewPosition]?
}

public struct NativeCapitalPartial: Hashable, Sendable {
    public let assets: Money
    public let liabilities: Money
    public let netWorth: Money
    public let estimates: CapitalSnapshot.Estimates
}

public enum NativeCapitalMissing: Hashable, Sendable {
    case price(holding: EntityID<AssetPosition>, name: String)
    case rate(Currency)
    case opening(unit: EntityID<AccountUnit>, name: String)
    case value(id: String, name: String)
}

public struct NativeOverviewLiabilityChange: Hashable, Sendable {
    public let amount: Money
    public let basisDate: FinancialDate
    public let compactPercent: ExactDecimal?
    public let isEstimated: Bool
}

public struct NativeCapitalToday: Hashable, Sendable {
    public let assets: [NativeOverviewPosition]
    public let liabilities: [NativeOverviewPosition]
    public let assetTotal: Money?
    public let liabilityTotal: Money?
    public let netWorth: Money?
    public let estimates: CapitalSnapshot.Estimates

    public init(read: FinancialEngineRead, query: NativeOverviewQuery) throws {
        let current = try NativeOverviewCapitalSources.capture(read: read, query: query, cutoff: query.today)
        assets = try current.positions(liabilities: false)
        liabilities = try current.positions(liabilities: true)
        assetTotal = try current.assets.map(NativeOverviewCapitalRead.money)
        liabilityTotal = try current.liabilities.map(NativeOverviewCapitalRead.money)
        netWorth = try current.netWorth.map(NativeOverviewCapitalRead.money)
        estimates = try current.estimates
    }
}

public struct NativeOverviewCapital: Hashable, Sendable {
    public let asOf: FinancialDate
    public let assets: [NativeOverviewPosition]
    public let liabilities: [NativeOverviewPosition]
    public let assetTotal: Money?
    public let liabilityTotal: Money?
    public let liabilityChange: NativeOverviewLiabilityChange?
    public let netWorth: Money?
    public let partial: NativeCapitalPartial?
    public let missing: [NativeCapitalMissing]
    public let monthly: [NativeOverviewCapitalPoint]
    public let monthChange: Money?
    public let cashFlow: Money?
    public let valuationChange: Money?
    public let gaps: [String]
    public let estimates: CapitalSnapshot.Estimates
    public let changeEstimated: Bool
    public let cashFlowEstimated: Bool
    public let valuationEstimated: Bool

    public enum ComparisonGap: Hashable, Sendable {
        case future, noEarlierSnapshot, incomplete
    }

    public let comparisonGap: ComparisonGap?
}
