import Foundation
import VeyrandiCore

enum NativeOverviewCapitalRoute: Hashable, Sendable {
    case account(EntityID<AccountUnit>), debt(EntityID<Debt>), holding(EntityID<AssetPosition>)
    case noncash(EntityID<NoncashPosition>)
}

struct NativeOverviewCapitalRow {
    let id: String
    let name: String
    let route: NativeOverviewCapitalRoute
    let signed: ExactQuantity?
    var assumedLiability = false
    var signKnown = true
    var isConverted = false
    var gap: NativeOverviewPosition.Gap?
    var currency: Currency?
    var isLiability: Bool {
        guard let signed, signed.value != .zero else { return assumedLiability }
        return signed.value.isNegative
    }

    func magnitude() throws -> ExactQuantity? {
        try signed.map { try $0.value.isNegative ? $0.scaled(by: .one.negated()) : $0 }
    }

    func view(share: ExactRational?, percent: ExactDecimal?) throws -> NativeOverviewPosition {
        let exact = try magnitude()
        let amount = try exact.map(NativeOverviewCapitalRead.money)
        let converted = isConverted && amount != nil
        let estimated = try NativeOverviewCapitalRead.estimated(exact, converted: converted)
        switch route {
        case .account(let unit):
            return .init(
                id: id, name: name, kind: .account, amount: amount, accountUnitID: unit,
                debtID: nil, holdingID: nil, share: share, compactPercent: percent, isEstimated: estimated,
                isConverted: converted, gap: gap)
        case .debt(let debt):
            return .init(
                id: id, name: name, kind: .debt, amount: amount, accountUnitID: nil,
                debtID: debt, holdingID: nil, share: share, compactPercent: percent, isEstimated: estimated,
                isConverted: converted, gap: gap)
        case .holding(let holding):
            return .init(
                id: id, name: name, kind: .holding, amount: amount, accountUnitID: nil,
                debtID: nil, holdingID: holding, share: share, compactPercent: percent, isEstimated: estimated,
                isConverted: converted,
                gap: amount == nil ? gap : nil)
        case .noncash(let noncash):
            return .init(
                id: id, name: name, kind: .noncash, amount: amount, accountUnitID: nil, debtID: nil, holdingID: nil,
                noncashID: noncash, share: share, compactPercent: percent, isEstimated: estimated,
                isConverted: converted, gap: gap)
        }
    }
}

struct NativeOverviewCapitalRead {
    let rows: [NativeOverviewCapitalRow]
    let assets: ExactQuantity?
    let liabilities: ExactQuantity?
    let netWorth: ExactQuantity?
    let quantities: [EntityID<AssetPosition>: ExactRational]
    let debts: [EntityID<Debt>: ExactQuantity?]
    let noncash: [EntityID<NoncashPosition>: ExactQuantity]
    let gaps: [String]

    var estimates: CapitalSnapshot.Estimates {
        get throws {
            try .init(
                assets: Self.estimated(assets, converted: rows.contains { !$0.isLiability && $0.isConverted }),
                liabilities: liabilitiesEstimated,
                netWorth: netWorthEstimated)
        }
    }

    var liabilitiesEstimated: Bool {
        get throws {
            try Self.estimated(liabilities, converted: rows.contains { $0.isLiability && $0.isConverted })
        }
    }

    var netWorthEstimated: Bool {
        get throws {
            try Self.estimated(netWorth, converted: rows.contains(where: \.isConverted))
        }
    }

    static func estimated(_ value: ExactQuantity?, converted: Bool) throws -> Bool {
        guard let value else { return false }
        return try converted || ReportQualification.wasRounded(value)
    }

    static func money(_ value: ExactQuantity) throws -> Money {
        guard case .money(let currency) = value.unit else { throw DomainValidationError.currencyMismatch }
        return try MoneyCalculations.quantize(value, using: .init(scale: currency.minorUnits)).money
    }

    func allPositions() throws -> [NativeOverviewPosition] {
        try positions(liabilities: false) + positions(liabilities: true)
    }

    func positions(liabilities: Bool) throws -> [NativeOverviewPosition] {
        let selected = try rows.filter { $0.isLiability == liabilities }.sorted { left, right in
            let first = try left.magnitude()?.value
            let second = try right.magnitude()?.value
            if let first, let second {
                let order = try first.compared(to: second)
                if order != .orderedSame { return order == .orderedDescending }
            } else if first != nil {
                return true
            } else if second != nil {
                return false
            }
            return left.id < right.id
        }
        let values = try selected.map { try $0.magnitude()?.value }
        let weights = values.compactMap { $0 }
        let percentages = try weights.count == selected.count ? PercentageAllocation.allocate(weights, scale: 0) : nil
        let total = try weights.reduce(ExactRational.zero) { try $0.adding($1) }
        return try selected.indices.map { index in
            let share = try percentages == nil ? nil : weights[index].divided(by: total)
            return try selected[index].view(share: share, percent: percentages?[index])
        }
    }

    func partial(currency: Currency) throws -> NativeCapitalPartial? {
        let known = rows.filter { $0.signed != nil }
        guard netWorth == nil, !known.isEmpty else { return nil }
        let assets = try Self.total(known.filter { !$0.isLiability }, currency: currency)
        let liabilities = try Self.total(known.filter(\.isLiability), currency: currency)
        guard let assets, let liabilities else { return nil }
        let net = try assets.subtracting(liabilities)
        return try NativeCapitalPartial(
            assets: Self.money(assets), liabilities: Self.money(liabilities), netWorth: Self.money(net),
            estimates: .init(
                assets: Self.estimated(assets, converted: known.contains { !$0.isLiability && $0.isConverted }),
                liabilities: Self.estimated(
                    liabilities, converted: known.contains { $0.isLiability && $0.isConverted }),
                netWorth: Self.estimated(net, converted: known.contains(where: \.isConverted))))
    }

    var missing: [NativeCapitalMissing] {
        var result: [NativeCapitalMissing] = []
        for row in rows where row.signed == nil {
            let item: NativeCapitalMissing
            switch (row.gap, row.route) {
            case (.price, .holding(let holding)): item = .price(holding: holding, name: row.name)
            case (.rate, _) where row.currency != nil:
                guard let currency = row.currency else { continue }
                item = .rate(currency)
            case (.notOpened, .account(let unit)): item = .opening(unit: unit, name: row.name)
            default: item = .value(id: row.id, name: row.name)
            }
            if !result.contains(item) { result.append(item) }
        }
        return result
    }

    static func total(_ rows: [NativeOverviewCapitalRow], currency: Currency) throws -> ExactQuantity? {
        guard rows.allSatisfy({ $0.signed != nil }) else { return nil }
        return try rows.reduce(ExactQuantity(value: .zero, unit: .money(currency))) { total, row in
            guard let value = try row.magnitude() else { throw DomainValidationError.invalidState("capital total") }
            return try total.adding(value)
        }
    }
}
