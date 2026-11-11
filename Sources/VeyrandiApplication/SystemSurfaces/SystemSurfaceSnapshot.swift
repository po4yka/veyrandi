public import Foundation
public import VeyrandiCore

/// The one read that widgets, the Live Activity, notifications, and App Intents receive from the host app.
///
/// The host app is its only writer. Privacy is applied before the snapshot leaves the app: an app lock
/// removes all content, and hidden mode removes every amount and financial mark. Names and amounts that
/// remain are still subject to `lockScreenOutput` on Lock Screen and StandBy surfaces.
public struct SystemSurfaceSnapshot: Hashable, Sendable, Codable {
    public enum State: Hashable, Sendable, Codable {
        /// The app lock is on. No figure, name, or count leaves the app.
        case locked
        /// No financial content is available, for the stated reason.
        case unavailable(SystemSurfaceUnavailableReason)
        case ready(SystemSurfaceContent)
    }

    /// The time when the host app calculated the content. Surfaces show it when the content is stale.
    public let generatedAt: Date
    /// The financial day of the content, in `timeZoneID`.
    public let day: FinancialDate
    public let timeZoneID: String
    /// The interface locale of the app, so that system surfaces use the language that the person chose.
    public let localeIdentifier: String
    /// True when hidden mode was on. The content then holds no amount and no financial mark.
    public let amountsHidden: Bool
    public let lockScreenOutput: SystemSurfaceLockScreenOutput
    /// The palette of the app, so that the tint, the cover, and the chart ink of a surface follow it.
    public let palette: NativePalette
    public let state: State
    /// The other spaces of this device, with the same privacy projection, so that a widget can show its configured
    /// space. Empty unless `state` is `ready`.
    public let otherSpaces: [SystemSurfaceContent]

    public init(
        generatedAt: Date, day: FinancialDate, timeZoneID: String, localeIdentifier: String,
        amountsHidden: Bool, lockScreenOutput: SystemSurfaceLockScreenOutput, palette: NativePalette = .slate,
        state: State, otherSpaces: [SystemSurfaceContent] = []
    ) {
        self.generatedAt = generatedAt; self.day = day; self.timeZoneID = timeZoneID
        self.localeIdentifier = localeIdentifier; self.amountsHidden = amountsHidden
        self.lockScreenOutput = lockScreenOutput; self.palette = palette; self.state = state
        self.otherSpaces = otherSpaces
    }
}

extension SystemSurfaceSnapshot {
    /// Every space that a surface can show, with the current space first. Empty unless `state` is `ready`.
    public var spaces: [SystemSurfaceContent] {
        guard case .ready(let current) = state else { return [] }
        return [current] + otherSpaces
    }
}

/// The person's choice for Lock Screen and StandBy output. Hidden mode and the app lock take priority.
public enum SystemSurfaceLockScreenOutput: String, Hashable, Sendable, Codable, CaseIterable {
    /// Days, counts, and dates. No amounts and no names. The default.
    case generic
    case namesAndAmounts
}

public enum SystemSurfaceUnavailableReason: String, Hashable, Sendable, Codable {
    /// The app has no open space yet, for example before first-launch setup.
    case noSpace
    case noReportingCurrency
    /// The calculation failed. The surface shows no invented value.
    case calculationFailed
}

/// An amount as written to the snapshot file. Decoding validates it like a typed amount.
public struct SystemSurfaceAmount: Hashable, Sendable, Codable {
    public let money: Money
    /// True for a converted or estimated value. Surfaces mark it with "≈".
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

/// Content of one space. Every amount is nil while hidden mode is on, and also when the value is unavailable.
public struct SystemSurfaceContent: Hashable, Sendable, Codable {
    public let spaceID: UUID
    /// The space name as the person typed it.
    public let spaceName: String
    public let reportingCurrency: String
    public let cashFlow: SystemSurfaceCashFlow?
    /// The calendar month before `cashFlow`, for a widget that is configured for that period.
    public let previousCashFlow: SystemSurfaceCashFlow?
    /// The active expense-limit budgets in plan order.
    public let budgets: [SystemSurfaceBudget]
    public let accounts: SystemSurfaceAccounts?
    public let upcoming: SystemSurfaceUpcoming
    public let netWorth: SystemSurfaceNetWorth?
    /// The open trips that are in progress or ahead, by start date, with those in progress first.
    public let trips: [SystemSurfaceTrip]
    /// Active subscriptions with their monthly cost, for the subscription count intent.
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

    /// The main budget: the first active expense-limit budget in plan order.
    public var budget: SystemSurfaceBudget? { budgets.first }
    /// The open trip that is in progress, else the next open trip by start date.
    public var trip: SystemSurfaceTrip? { trips.first }
}

/// Recorded flow of the current calendar month, through `SystemSurfaceSnapshot.day`.
public struct SystemSurfaceCashFlow: Hashable, Sendable, Codable {
    public struct Week: Hashable, Sendable, Codable {
        /// The part of the week inside the month.
        public let dates: FinancialDateRange
        /// Recorded expense of the week. Nil when hidden, incomplete, or after today.
        public let expense: SystemSurfaceAmount?
        /// Whether the week has recorded income. False while hidden: the income marker is a financial mark.
        public let hasIncome: Bool
        public let isCurrent: Bool

        public init(dates: FinancialDateRange, expense: SystemSurfaceAmount?, hasIncome: Bool, isCurrent: Bool) {
            self.dates = dates; self.expense = expense; self.hasIncome = hasIncome; self.isCurrent = isCurrent
        }
    }

    public struct Category: Hashable, Sendable, Codable {
        public let categoryID: UUID?
        /// Nil for Uncategorized.
        public let name: String?
        public let amount: SystemSurfaceAmount?
        /// The asset name of the stored category glyph. Nil for Uncategorized.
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
    /// Every expense category of the month, largest first. Surfaces show the top rows and group the rest as Other.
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
    /// One category envelope in the current period, in rank order.
    public struct Envelope: Hashable, Sendable, Codable {
        public let id: UUID
        public let name: String
        /// Negative when the envelope is over. Nil when hidden or when its spending is incomplete.
        public let remaining: SystemSurfaceAmount?
        /// Nil while hidden: "over" is a financial status.
        public let isOver: Bool?

        public init(id: UUID, name: String, remaining: SystemSurfaceAmount?, isOver: Bool?) {
            self.id = id; self.name = name; self.remaining = remaining; self.isOver = isOver
        }
    }

    public let budgetID: UUID
    public let name: String
    /// The current budget period.
    public let period: FinancialDateRange
    /// Whole days after `SystemSurfaceSnapshot.day` until the period end: 6 on 24 September of a September period.
    public let daysLeft: Int
    public let limit: SystemSurfaceAmount?
    public let spent: SystemSurfaceAmount?
    /// Negative when the budget is over.
    public let remaining: SystemSurfaceAmount?
    /// Nil while hidden: "over" is a financial status.
    public let isOver: Bool?
    /// Cumulative spending per day of the period through today, as plotted values. Empty while hidden.
    public let cumulative: [Double]
    public let envelopes: [Envelope]
    /// The even-pace amount of each day of the whole period, as plotted values. Empty while hidden or unknown.
    public let evenPace: [Double]
    /// The even-pace amount at today as a share of the limit, for the tick. Nil while hidden or unknown.
    public let paceShare: Double?
    /// The amount above the even pace while the limit is not reached. Nil when on pace, over, hidden or unknown.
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
        /// The balance in the account currency.
        public let original: SystemSurfaceAmount?
        /// The balance in the reporting currency. Equal to `original` for a reporting-currency account.
        public let converted: SystemSurfaceAmount?
        /// True when the row has no converted value because a rate is missing. It stays while hidden.
        public let isMissingRate: Bool

        public init(
            unitID: UUID, name: String, currency: String, original: SystemSurfaceAmount?,
            converted: SystemSurfaceAmount?, isMissingRate: Bool = false
        ) {
            self.unitID = unitID; self.name = name; self.currency = currency
            self.original = original; self.converted = converted; self.isMissingRate = isMissingRate
        }
    }

    /// The total of the rows in the reporting currency. Nil when hidden or when a row has no converted value.
    public let total: SystemSurfaceAmount?
    /// The number of rows without a converted value, so the total is incomplete.
    public let missingRates: Int
    /// The latest date of the exchange rates in use, when a row is converted.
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
        /// The record to open for a recorded future operation.
        public let eventID: UUID?
        /// The subscription to open for a renewal.
        public let subscriptionID: UUID?
        /// The paying account, when the plan or record names one.
        public let accountName: String?

        public init(
            id: String, date: FinancialDate, title: String, amount: SystemSurfaceAmount?, kind: Kind,
            eventID: UUID?, subscriptionID: UUID?, accountName: String?
        ) {
            self.id = id; self.date = date; self.title = title; self.amount = amount; self.kind = kind
            self.eventID = eventID; self.subscriptionID = subscriptionID; self.accountName = accountName
        }
    }

    /// The last day of the 14-day horizon that starts today.
    public let horizonEnd: FinancialDate
    /// The total of all items in the reporting currency. Nil when hidden, mixed, or incomplete.
    public let total: SystemSurfaceAmount?
    /// Items by date, then title.
    public let items: [Item]

    public init(horizonEnd: FinancialDate, total: SystemSurfaceAmount?, items: [Item]) {
        self.horizonEnd = horizonEnd; self.total = total; self.items = items
    }

    /// The next occurrence whose title matches `title`, ignoring case: the answer to "When is rent due?".
    public func next(titled title: String) -> Item? {
        items.filter { $0.title.compare(title, options: .caseInsensitive) == .orderedSame }
            .min { ($0.date, $0.id) < ($1.date, $1.id) }
    }

    /// Each title once, in alphabetical order, for the entity query of the due intent.
    public var titles: [String] { Set(items.map(\.title)).sorted() }
}

public struct SystemSurfaceNetWorth: Hashable, Sendable, Codable {
    public let value: SystemSurfaceAmount?
    /// The change since `changeSince`, the end of the previous month.
    public let change: SystemSurfaceAmount?
    public let changeSince: FinancialDate?
    /// Month-end values, oldest first, then today, as plotted values. Empty while hidden.
    public let trend: [Double]

    public init(
        value: SystemSurfaceAmount?, change: SystemSurfaceAmount?, changeSince: FinancialDate?, trend: [Double]
    ) {
        self.value = value; self.change = change; self.changeSince = changeSince; self.trend = trend
    }
}

public struct SystemSurfaceTrip: Hashable, Sendable, Codable {
    public let tripID: UUID
    public let name: String
    public let dates: FinancialDateRange
    /// The currency of the trip budget. It stays while hidden, so a mask shows the trip currency.
    public let currency: String
    public let planned: SystemSurfaceAmount?
    /// Nil when hidden or when a linked record has no converted value.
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
    /// The monthly cost of the active subscriptions in the reporting currency, when it is known.
    public let monthlyCost: SystemSurfaceAmount?

    public init(activeCount: Int, monthlyCost: SystemSurfaceAmount?) {
        self.activeCount = activeCount
        self.monthlyCost = monthlyCost
    }
}
