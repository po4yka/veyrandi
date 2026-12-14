public import VeyrandiCore

public struct NativeLifeTimeRefunds: Sendable {
    private struct Lot: Sendable {
        var credit: ExactDecimal
        let factor: ExactRational
        let currency: Currency
        let date: FinancialDate

        init(credit: Money, purchase: Money, date: FinancialDate) throws {
            self.credit = credit.amount
            factor = try ExactRational(purchase.amount).divided(by: ExactRational(credit.amount))
            currency = purchase.currency
            self.date = date
        }
    }

    private struct Coverage: Sendable {
        let currency: Currency
        let lots: [Lot]
        var categories: [EntityID<VeyrandiCore.Category>?: [Lot]] = [:]
        var splits: [EntityID<ClassificationSplit>: [Lot]] = [:]

        init(currency: Currency, lots: [Lot], splits: [ClassificationSplit]) throws {
            self.currency = currency
            self.lots = lots
            guard !splits.isEmpty else {
                categories[nil] = lots
                return
            }
            var index = 0
            var remainder = lots.first?.credit ?? .zero
            for split in splits {
                var needed = split.amount.amount
                while needed.isPositive {
                    guard index < lots.count else { throw DomainValidationError.invalidValue("refund coverage") }
                    var lot = lots[index]
                    lot.credit = min(needed, remainder)
                    self.splits[split.id, default: []].append(lot)
                    categories[split.category?.id, default: []].append(lot)
                    needed = try needed.subtracting(lot.credit)
                    remainder = try remainder.subtracting(lot.credit)
                    if remainder.isZero {
                        index += 1
                        if index < lots.count { remainder = lots[index].credit }
                    }
                }
            }
        }
    }

    private var coverage: [EntityID<EventComponent>: Result<Coverage, any Error>] = [:]

    public init(events: [LedgerEvent]) {
        let refunds = events.filter { !$0.content.annotations.refundLinks.isEmpty }
        guard !refunds.isEmpty else { return }
        var dates: [EntityID<EventComponent>: FinancialDate] = [:]
        for event in events {
            for component in event.components where component.purpose == .expense {
                dates[component.id] = event.dates.financialDate
            }
        }
        capture(refunds) { dates[$0] }
    }

    public init(ledger: LedgerBook) {
        capture(ledger.linkedRefunds, purchaseDate: ledger.expenseDate)
    }

    private mutating func capture(
        _ refunds: some Sequence<LedgerEvent>, purchaseDate: (EntityID<EventComponent>) -> FinancialDate?
    ) {
        for event in refunds {
            let groups = Dictionary(grouping: event.content.annotations.refundLinks, by: \.refund.id)
            for component in event.components where component.purpose == .refund {
                guard let links = groups[component.id] else { continue }
                coverage[component.id] = Result {
                    var lots: [Lot] = []
                    var unassigned = component.amount
                    for link in links where link.metadata.state.hasFinancialEffect {
                        let date = event.dates.financialDate
                        if let id = link.purchase?.id {
                            guard let purchase = link.allocation.coverageBasis?.purchaseMoney,
                                let date = purchaseDate(id)
                            else {
                                throw DomainValidationError.missingReference("refund purchase basis")
                            }
                            lots.append(try Lot(credit: link.amount, purchase: purchase, date: date))
                        } else {
                            lots.append(try Lot(credit: link.amount, purchase: link.amount, date: date))
                        }
                        unassigned = try unassigned.subtracting(link.amount)
                    }
                    if unassigned.isPositive {
                        lots.append(try Lot(credit: unassigned, purchase: unassigned, date: event.dates.financialDate))
                    }
                    return try Coverage(
                        currency: component.amount.currency, lots: lots,
                        splits: event.content.classifications.filter { $0.component.id == component.id })
                }
            }
        }
    }

    private enum Selection {
        case whole
        case classified(category: EntityID<VeyrandiCore.Category>?, split: EntityID<ClassificationSplit>?)

        var category: EntityID<VeyrandiCore.Category>? {
            if case .classified(let category, _) = self { return category }
            return nil
        }

        func lots(in coverage: Coverage) -> [Lot] {
            switch self {
            case .whole: return coverage.lots
            case .classified(_, let split?): return coverage.splits[split] ?? []
            case .classified(let category, nil): return coverage.categories[category] ?? []
            }
        }
    }

    public func parts(
        component: EntityID<EventComponent>, original: Money, date: FinancialDate
    ) throws -> [NativeLifeTimePart] {
        try parts(component: component, original: original, date: date, share: .one, selection: .whole)
    }

    public func parts(
        component: EntityID<EventComponent>, original: Money, date: FinancialDate, share: ExactRational = .one,
        category: EntityID<VeyrandiCore.Category>?
    ) throws -> [NativeLifeTimePart] {
        try parts(
            component: component, original: original, date: date, share: share,
            selection: .classified(category: category, split: nil))
    }

    public func parts(split: ClassificationSplit, date: FinancialDate) throws -> [NativeLifeTimePart] {
        try parts(
            component: split.component.id, original: split.amount, date: date, share: .one,
            selection: .classified(category: split.category?.id, split: split.id))
    }

    public func parts(for row: FinancialReportRow) throws -> [NativeLifeTimePart] {
        try parts(
            component: row.component.id, original: row.original, date: row.date, share: row.share,
            selection: .classified(category: row.category?.id, split: row.split?.id))
    }

    private func parts(
        component: EntityID<EventComponent>, original: Money, date: FinancialDate, share: ExactRational,
        selection: Selection
    ) throws -> [NativeLifeTimePart] {
        let category = selection.category
        let amount = try ExactRational(original.amount).multiplied(by: share)
        guard let indexed = coverage[component] else {
            return [.init(kind: .refund, amount: amount, currency: original.currency, date: date, category: category)]
        }
        let covered = try indexed.get()
        try original.require(currency: covered.currency)
        let lots = selection.lots(in: covered)
        let credit = try lots.reduce(ExactDecimal.zero) { try $0.adding($1.credit) }
        guard credit.isPositive else { throw DomainValidationError.missingReference("refund classification") }
        let fraction = try amount.divided(by: ExactRational(credit))
        return try lots.map { lot in
            .init(
                kind: .refund,
                amount: try ExactRational(lot.credit).multiplied(by: lot.factor).multiplied(by: fraction),
                currency: lot.currency, date: date, valuation: lot.date, category: category)
        }
    }
}

extension NativeLifeTime {
    public func refundValue(
        component: EventComponent, on date: FinancialDate, refunds: NativeLifeTimeRefunds
    ) throws -> Result<NativeLifeTimeValue, LifeTimeGap> {
        try value(of: refunds.parts(component: component.id, original: component.amount, date: date))
    }

    public func value(of parts: [NativeLifeTimePart]) throws -> Result<NativeLifeTimeValue, LifeTimeGap> {
        var total = ExactRational.zero
        for part in parts {
            switch try equivalent(of: Money(.one, currency: part.currency), on: part.valuation) {
            case .failure(let gap): return .failure(gap)
            case .success(let one):
                total = try total.adding(one.hours.multiplied(by: part.amount))
            }
        }
        return .success(try NativeLifeTimeValue(hours: total))
    }
}
