public import VeyrandiCore

public enum NativeCheckGap: Hashable, Sendable {
    case chooseCategory
    case noBudget
    case noCurrentPeriod
    case missingRate(NativeMissingRate)
    case currencySettingsUnavailable
    case setPayBasis
    case noSaving
    case noGoal
    case noSavingRate(String)
    case parts(NativePayInPartsGap)
    case noIndependenceInputs
    case independence(IndependenceGap)
}

public enum NativeCheckLine<Value: Hashable & Sendable>: Hashable, Sendable {
    case value(Value)
    case unavailable(NativeCheckGap)
}

extension NativeCheckLine {
    public var missingRate: NativeMissingRate? {
        if case .unavailable(.missingRate(let rate)) = self { return rate }
        return nil
    }
}

public enum NativeRepeat: String, Hashable, Sendable, CaseIterable { case weekly, monthly, yearly }

public struct NativeEnvelope: Hashable, Sendable {
    public let name: String
    public let period: FinancialDateRange
    public let remaining: Money
    public let exactRemaining: ExactQuantity
    public var isEstimated = false
}

public struct NativeEnvelopeAfter: Hashable, Sendable {
    public let envelope: NativeEnvelope
    public let after: Money
    public let exactAfter: ExactQuantity
    public var isEstimated = false
    public var isOver: Bool { exactAfter.value.isNegative }
}

public struct NativeAllowanceAfter: Hashable, Sendable {
    public let days: Int
    public let before: Money
    public let perDay: Money
    public let shortBy: Money?

    public init(days: Int, before: Money, perDay: Money, shortBy: Money? = nil) {
        self.days = days; self.before = before; self.perDay = perDay; self.shortBy = shortBy
    }
}

public struct NativeSavingTime: Hashable, Sendable {
    public let months: ExactDecimal
    public let perMonth: Money
    public let period: FinancialDateRange

    public init(months: ExactDecimal, perMonth: Money, period: FinancialDateRange) {
        self.months = months; self.perMonth = perMonth; self.period = period
    }
}

public struct NativeRepeatedCost: Hashable, Sendable {
    public let years: Int
    public let total: Money
}

public struct NativeGoalDelay: Hashable, Sendable {
    public let goal: String
    public let days: Int
    public let perDay: Money

    public init(goal: String, days: Int, perDay: Money) {
        self.goal = goal; self.days = days; self.perDay = perDay
    }
}

public struct NativeMissingRate: Hashable, Sendable {
    public let sources: [Currency]
    public let target: Currency
    public let asOf: FinancialDate
}

public enum NativeNetTotal: Hashable, Sendable {
    case value(Money)
    case missingRate(NativeMissingRate)
    case currencySettingsUnavailable
}

public struct NativeSimilarPurchases: Hashable, Sendable {
    public let count: Int
    public let total: NativeNetTotal
}

public struct NativePurchaseCheck: Hashable, Sendable {
    public let price: Money
    public let envelope: NativeCheckLine<NativeEnvelopeAfter>
    public let allowance: NativeCheckLine<NativeAllowanceAfter>
    public let workHours: NativeCheckLine<ExactRational>
    public let goalDelay: NativeCheckLine<NativeGoalDelay>
    public let similar: NativeCheckLine<NativeSimilarPurchases>
    public let yearlyCost: Money?
    public let parts: NativeCheckLine<NativePayInPartsPreview>?
    public let wait: NativeCheckLine<NativeRequiredWait>
    public var savingTime: NativeCheckLine<NativeSavingTime> = .unavailable(.noSaving)
    public var repeatedCosts: [NativeRepeatedCost] = []
    public var independence: NativeCheckLine<NativeIndependenceDelay> = .unavailable(.noIndependenceInputs)
    public var waitDays: NativeCheckLine<Int> {
        switch wait {
        case .value(let wait): .value(wait.days)
        case .unavailable(let gap): .unavailable(gap)
        }
    }

    public func missingRate(includingTotal: Bool) -> NativeMissingRate? {
        var total: NativeMissingRate?
        if includingTotal, case .value(let value) = similar, case .missingRate(let rate) = value.total { total = rate }
        return envelope.missingRate ?? workHours.missingRate ?? goalDelay.missingRate ?? total
            ?? savingTime.missingRate ?? waitDays.missingRate ?? independence.missingRate
    }
}

public struct NativePurchaseCheckInput: Hashable, Sendable {
    public var price: Money
    public var category: EntityID<VeyrandiCore.Category>?
    public var payees: Set<EntityID<Counterparty>>
    public var reportingCurrency: Currency?
    public var repeats: NativeRepeat?
    public var parts: NativePayInParts?
    public var payJob: NativeJob?

    public init(
        price: Money, category: EntityID<VeyrandiCore.Category>? = nil, payees: Set<EntityID<Counterparty>> = [],
        reportingCurrency: Currency? = nil, repeats: NativeRepeat? = nil, parts: NativePayInParts? = nil,
        payJob: NativeJob? = nil
    ) {
        self.payJob = payJob
        self.price = price
        self.category = category
        self.payees = payees
        self.reportingCurrency = reportingCurrency
        self.repeats = repeats
        self.parts = parts
    }
}

public enum NativePurchaseAnswer: Hashable, Sendable {
    case fits(NativeEnvelopeAfter)
    case over(NativeEnvelopeAfter)
    case allowance(NativeAllowanceAfter)
    case gap(NativeCheckGap)
}

extension NativePurchaseCheck {
    public var answer: NativePurchaseAnswer {
        switch (envelope, allowance) {
        case (.value(let value), _): if value.isOver { .over(value) } else { .fits(value) }
        case (_, .value(let value)): .allowance(value)
        case (.unavailable(let gap), _): .gap(gap)
        }
    }
}
