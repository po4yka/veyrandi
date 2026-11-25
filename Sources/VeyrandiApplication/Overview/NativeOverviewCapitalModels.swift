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
    public var gap: Gap?
}

public struct NativeOverviewCapitalPoint: Hashable, Sendable {
    public let date: FinancialDate
    public let assets: Money?
    public let liabilities: Money?
    public let netWorth: Money?
    public let change: Money?
    public let isEstimated: Bool
}

public struct NativeOverviewLiabilityChange: Hashable, Sendable {
    public let amount: Money
    public let basisDate: FinancialDate
    public let compactPercent: ExactDecimal?
    public let isEstimated: Bool
}

public struct NativeOverviewCapital: Hashable, Sendable {
    public let asOf: FinancialDate
    public let assets: [NativeOverviewPosition]
    public let liabilities: [NativeOverviewPosition]
    public let assetTotal: Money?
    public let liabilityTotal: Money?
    public let liabilityChange: NativeOverviewLiabilityChange?
    public let netWorth: Money?
    public let monthly: [NativeOverviewCapitalPoint]
    public let monthChange: Money?
    public let cashFlow: Money?
    public let valuationChange: Money?
    public let gaps: [String]
    public let isEstimated: Bool
}
