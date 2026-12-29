public import Foundation
public import VeyrandiCore

public struct SystemSurfaceSnapshot: Hashable, Sendable, Codable {
    public enum State: Hashable, Sendable, Codable {
        case locked
        case unavailable(SystemSurfaceUnavailableReason)
        case ready(SystemSurfaceContent)
    }

    public let generatedAt: Date
    public let day: FinancialDate
    public let timeZoneID: String
    public let localeIdentifier: String
    public let amountsHidden: Bool
    public let palette: NativePalette
    public let state: State
    public let otherSpaces: [SystemSurfaceContent]
    public let lifeTime: SystemSurfaceLifeTime?

    public init(
        generatedAt: Date, day: FinancialDate, timeZoneID: String, localeIdentifier: String,
        amountsHidden: Bool, palette: NativePalette = .slate,
        state: State, otherSpaces: [SystemSurfaceContent] = [], lifeTime: SystemSurfaceLifeTime? = nil
    ) {
        self.generatedAt = generatedAt; self.day = day; self.timeZoneID = timeZoneID
        self.localeIdentifier = localeIdentifier; self.amountsHidden = amountsHidden
        self.palette = palette; self.state = state
        self.otherSpaces = otherSpaces
        self.lifeTime = state == .locked || amountsHidden ? nil : lifeTime
    }
}

extension SystemSurfaceSnapshot {
    public var spaces: [SystemSurfaceContent] {
        guard case .ready(let current) = state else { return [] }
        return [current] + otherSpaces
    }
}

public enum SystemSurfaceUnavailableReason: String, Hashable, Sendable, Codable {
    case noSpace
    case noReportingCurrency
    case calculationFailed
}

public struct SystemSurfaceAmount: Hashable, Sendable, Codable {
    public let money: Money
    public let isEstimated: Bool

    public init(_ money: Money, isEstimated: Bool = false) {
        self.money = money
        self.isEstimated = isEstimated
    }

    private enum CodingKeys: String, CodingKey { case amount, currency, isEstimated }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let currency = try Currency(code: container.decode(String.self, forKey: .currency))
        money = try Money(container.decode(String.self, forKey: .amount), currency: currency)
        isEstimated = try container.decode(Bool.self, forKey: .isEstimated)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(money.amount.canonicalString, forKey: .amount)
        try container.encode(money.currency.code, forKey: .currency)
        try container.encode(isEstimated, forKey: .isEstimated)
    }
}

public struct SystemSurfaceContent: Hashable, Sendable, Codable {
    public let spaceID: UUID
    public let spaceName: String
    public let reportingCurrency: String
    public let cashFlow: SystemSurfaceCashFlow?
    public let previousCashFlow: SystemSurfaceCashFlow?
    public let budgets: [SystemSurfaceBudget]
    public let accounts: SystemSurfaceAccounts?
    public let upcoming: SystemSurfaceUpcoming
    public let netWorth: SystemSurfaceNetWorth?
    public let trips: [SystemSurfaceTrip]
    public let subscriptions: SystemSurfaceSubscriptions

    public init(
        spaceID: UUID, spaceName: String, reportingCurrency: String, cashFlow: SystemSurfaceCashFlow?,
        previousCashFlow: SystemSurfaceCashFlow? = nil, budgets: [SystemSurfaceBudget],
        accounts: SystemSurfaceAccounts?, upcoming: SystemSurfaceUpcoming, netWorth: SystemSurfaceNetWorth?,
        trips: [SystemSurfaceTrip], subscriptions: SystemSurfaceSubscriptions
    ) {
        self.spaceID = spaceID; self.spaceName = spaceName; self.reportingCurrency = reportingCurrency
        self.cashFlow = cashFlow; self.previousCashFlow = previousCashFlow; self.budgets = budgets
        self.accounts = accounts; self.upcoming = upcoming; self.netWorth = netWorth; self.trips = trips
        self.subscriptions = subscriptions
    }

    public var budget: SystemSurfaceBudget? { budgets.first }
    public var trip: SystemSurfaceTrip? { trips.first }
}

public struct SystemSurfaceCashFlow: Hashable, Sendable, Codable {
    public struct Week: Hashable, Sendable, Codable {
        public let dates: FinancialDateRange
        public let expense: SystemSurfaceAmount?
        public let hasIncome: Bool
        public let isCurrent: Bool

        public init(dates: FinancialDateRange, expense: SystemSurfaceAmount?, hasIncome: Bool, isCurrent: Bool) {
            self.dates = dates; self.expense = expense; self.hasIncome = hasIncome; self.isCurrent = isCurrent
        }
    }

    public struct Category: Hashable, Sendable, Codable {
        public let categoryID: UUID?
        public let name: String?
        public let amount: SystemSurfaceAmount?
        public let icon: String?

        public init(categoryID: UUID?, name: String?, amount: SystemSurfaceAmount?, icon: String? = nil) {
            self.categoryID = categoryID; self.name = name; self.amount = amount; self.icon = icon
        }

        init(_ category: NativeOverviewCategory, amount: SystemSurfaceAmount?) {
            self.init(
                categoryID: category.categoryID?.rawValue, name: category.name, amount: amount,
                icon: category.icon?.rawValue)
        }
    }

    public let period: FinancialDateRange
    public let difference: SystemSurfaceAmount?
    public let income: SystemSurfaceAmount?
    public let expense: SystemSurfaceAmount?
    public let weeks: [Week]
    public let categories: [Category]

    public init(
        period: FinancialDateRange, difference: SystemSurfaceAmount?, income: SystemSurfaceAmount?,
        expense: SystemSurfaceAmount?, weeks: [Week], categories: [Category]
    ) {
        self.period = period; self.difference = difference; self.income = income; self.expense = expense
        self.weeks = weeks; self.categories = categories
    }
}

public struct SystemSurfaceBudget: Hashable, Sendable, Codable {
    public struct Envelope: Hashable, Sendable, Codable {
        public let id: UUID
        public let name: String
        public let remaining: SystemSurfaceAmount?
        public let isOver: Bool?

        public init(id: UUID, name: String, remaining: SystemSurfaceAmount?, isOver: Bool?) {
            self.id = id; self.name = name; self.remaining = remaining; self.isOver = isOver
        }
    }

    public let budgetID: UUID
    public let name: String
    public let period: FinancialDateRange
    public let daysLeft: Int
    public let limit: SystemSurfaceAmount?
    public let spent: SystemSurfaceAmount?
    public let remaining: SystemSurfaceAmount?
    public let isOver: Bool?
    public let cumulative: [Double]
    public let envelopes: [Envelope]
    public let evenPace: [Double]
    public let paceShare: Double?
    public let aheadBy: SystemSurfaceAmount?

    public init(
        budgetID: UUID, name: String, period: FinancialDateRange, daysLeft: Int, limit: SystemSurfaceAmount?,
        spent: SystemSurfaceAmount?, remaining: SystemSurfaceAmount?, isOver: Bool?, cumulative: [Double],
        envelopes: [Envelope] = [], evenPace: [Double] = [], paceShare: Double? = nil,
        aheadBy: SystemSurfaceAmount? = nil
    ) {
        self.budgetID = budgetID; self.name = name; self.period = period; self.daysLeft = daysLeft
        self.limit = limit; self.spent = spent; self.remaining = remaining; self.isOver = isOver
        self.cumulative = cumulative; self.envelopes = envelopes
        self.evenPace = evenPace; self.paceShare = paceShare; self.aheadBy = aheadBy
    }
}

public struct SystemSurfaceAccounts: Hashable, Sendable, Codable {
    public struct Row: Hashable, Sendable, Codable {
        public let unitID: UUID
        public let name: String
        public let currency: String
        public let original: SystemSurfaceAmount?
        public let converted: SystemSurfaceAmount?
        public let isMissingRate: Bool

        public init(
            unitID: UUID, name: String, currency: String, original: SystemSurfaceAmount?,
            converted: SystemSurfaceAmount?, isMissingRate: Bool = false
        ) {
            self.unitID = unitID; self.name = name; self.currency = currency
            self.original = original; self.converted = converted; self.isMissingRate = isMissingRate
        }
    }

    public let total: SystemSurfaceAmount?
    public let missingRates: Int
    public let ratesDate: FinancialDate?
    public let rows: [Row]

    public init(total: SystemSurfaceAmount?, missingRates: Int, ratesDate: FinancialDate?, rows: [Row]) {
        self.total = total; self.missingRates = missingRates; self.ratesDate = ratesDate; self.rows = rows
    }
}

public struct SystemSurfaceUpcoming: Hashable, Sendable, Codable {
    public struct Item: Hashable, Sendable, Codable {
        // swiftlint:disable:next nesting
        public enum Kind: String, Hashable, Sendable, Codable { case subscription, recorded }
        public let id: String
        public let date: FinancialDate
        public let title: String
        public let amount: SystemSurfaceAmount?
        public let kind: Kind
        public let eventID: UUID?
        public let subscriptionID: UUID?
        public let accountName: String?
        public let icon: String?
        public let service: String?

        public init(
            id: String, date: FinancialDate, title: String, amount: SystemSurfaceAmount?, kind: Kind,
            eventID: UUID?, subscriptionID: UUID?, accountName: String?, icon: String? = nil, service: String? = nil
        ) {
            self.id = id; self.date = date; self.title = title; self.amount = amount; self.kind = kind
            self.eventID = eventID; self.subscriptionID = subscriptionID; self.accountName = accountName
            self.icon = icon; self.service = service
        }
    }

    public let horizonEnd: FinancialDate
    public let total: SystemSurfaceAmount?
    public let items: [Item]

    public init(horizonEnd: FinancialDate, total: SystemSurfaceAmount?, items: [Item]) {
        self.horizonEnd = horizonEnd; self.total = total; self.items = items
    }

    public func coversNext14Days(on day: FinancialDate) -> Bool {
        day.days(to: horizonEnd) >= 13
    }

    public enum DueAnswer: Hashable, Sendable {
        case payment(Item)
        case noneDue
        case needsUpdate
    }

    public func answer(titled title: String, on today: FinancialDate, snapshotDay: FinancialDate) -> DueAnswer {
        guard snapshotDay <= today else { return .needsUpdate }
        let match = items.filter {
            $0.date <= horizonEnd && (0..<14).contains(today.days(to: $0.date))
                && $0.title.compare(title, options: .caseInsensitive) == .orderedSame
        }.min { ($0.date, $0.id) < ($1.date, $1.id) }
        if let match { return .payment(match) }
        return coversNext14Days(on: today) ? .noneDue : .needsUpdate
    }

    public var titles: [String] { Set(items.map(\.title)).sorted() }
}

public struct SystemSurfaceNetWorth: Hashable, Sendable, Codable {
    public let value: SystemSurfaceAmount?
    public let change: SystemSurfaceAmount?
    public let changeSince: FinancialDate?
    public let trend: [Double?]

    public var trendRuns: [Range<Int>] { trend.split(separator: nil).map(\.indices) }

    public init(
        value: SystemSurfaceAmount?, change: SystemSurfaceAmount?, changeSince: FinancialDate?, trend: [Double?]
    ) {
        self.value = value; self.change = change; self.changeSince = changeSince; self.trend = trend
    }
}

public struct SystemSurfaceTrip: Hashable, Sendable, Codable {
    public let tripID: UUID
    public let name: String
    public let dates: FinancialDateRange
    public let currency: String
    public let planned: SystemSurfaceAmount?
    public let spent: SystemSurfaceAmount?

    public init(
        tripID: UUID, name: String, dates: FinancialDateRange, currency: String, planned: SystemSurfaceAmount?,
        spent: SystemSurfaceAmount?
    ) {
        self.tripID = tripID; self.name = name; self.dates = dates; self.currency = currency
        self.planned = planned; self.spent = spent
    }
}

public struct SystemSurfaceSubscriptions: Hashable, Sendable, Codable {
    public let activeCount: Int
    public let monthlyCost: SystemSurfaceAmount?

    public init(activeCount: Int, monthlyCost: SystemSurfaceAmount?) {
        self.activeCount = activeCount
        self.monthlyCost = monthlyCost
    }
}
