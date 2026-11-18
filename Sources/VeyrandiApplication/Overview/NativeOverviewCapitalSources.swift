import Foundation
import VeyrandiCore

enum NativeOverviewCapitalSources {
    static func capture(
        read: FinancialEngineRead, query: NativeOverviewQuery, cutoff: FinancialDate
    ) throws -> NativeOverviewCapitalRead {
        try Task.checkCancellation()
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: query.reportingCurrency, rates: query.rates)
        let debts = read.ledger.capital.debts.filter {
            $0.debt.metadata.state.hasFinancialEffect && $0.opened <= cutoff
        }
        let linked = Set(debts.compactMap { $0.debt.definition.liabilityAccount?.id })
        var rows = try accounts(read: read, context: context, linked: linked)
        var debtValues: [EntityID<Debt>: ExactQuantity?] = [:]
        for plan in debts {
            let entry = try debtRow(plan, read: read, query: query, context: context)
            debtValues[plan.debt.id] = .some(entry.signed)
            rows.append(entry.row)
        }
        let holdings = try holdings(read: read, query: query, context: context)
        rows.append(contentsOf: holdings.rows)
        let noncash = try noncash(read: read, context: context, rows: &rows)
        let economic = try rows.map { row in
            try EconomicPosition(identity: row.id, spaceID: read.ledger.spaceID, kind: .signedCash, value: row.signed)
        }
        let net = try NetWorthEngine.evaluate(economic, context: context, currentBasis: read.basis)
        let netWorth = net.value.flatMap { $0.missingIdentities.isEmpty ? $0.knownTotal : nil }
        let knownSides = rows.allSatisfy(\.signKnown)
        return try .init(
            rows: rows,
            assets: knownSides
                ? NativeOverviewCapitalRead.total(rows.filter { !$0.isLiability }, currency: query.reportingCurrency)
                : nil,
            liabilities: knownSides
                ? NativeOverviewCapitalRead.total(rows.filter(\.isLiability), currency: query.reportingCurrency) : nil,
            netWorth: netWorth, quantities: holdings.quantities, debts: debtValues, noncash: noncash,
            gaps: net.gaps)
    }

    private static func debtRow(
        _ plan: DebtPlan, read: FinancialEngineRead, query: NativeOverviewQuery, context: FinancialCalculationContext
    ) throws -> (row: NativeOverviewCapitalRow, signed: ExactQuantity?) {
        // A debt that cannot be evaluated is a row without a value, so the other rows still read and net
        // worth shows the gap. A stale read is not a debt defect and still fails the whole read.
        let value: ExactQuantity?
        do {
            let input = try plan.calculation(events: read.ledger.events)
            let result = try DebtEngine.evaluate(input, context: context, currentBasis: read.basis)
            value = try result.value.map {
                try $0.principal.adding($0.interest).adding($0.fees).subtracting($0.overpayment)
            }
        } catch let error as DomainValidationError where error != .conflict {
            value = nil
        }
        let sourceSigned = try value.map {
            try plan.debt.definition.direction == .owed ? $0.scaled(by: .one.negated()) : $0
        }
        let signed = try sourceSigned.flatMap { try convert($0, context: context) }
        let liability =
            sourceSigned.map {
                $0.value.isNegative || ($0.value.isZero && plan.debt.definition.direction == .owed)
            } ?? (plan.debt.definition.direction == .owed)
        return (
            NativeOverviewCapitalRow(
                id: "debt:\(plan.debt.id.rawValue)", name: plan.debt.definition.name,
                route: .debt(plan.debt.id), signed: signed,
                assumedLiability: liability, signKnown: sourceSigned != nil,
                isEstimated: plan.debt.definition.principal.currency != query.reportingCurrency), signed
        )
    }

    private static func accounts(
        read: FinancialEngineRead, context: FinancialCalculationContext, linked: Set<EntityID<AccountUnit>>
    ) throws -> [NativeOverviewCapitalRow] {
        let accounts = Dictionary(uniqueKeysWithValues: read.ledger.accounts.map { ($0.id, $0) })
        let balances = try read.balances(asOf: context.cutoff)
        return try read.ledger.units.filter { $0.metadata.state.hasFinancialEffect && !linked.contains($0.id) }
            .compactMap { unit in
                guard let account = accounts[unit.account.id], account.metadata.state.hasFinancialEffect,
                    account.inclusion.inTotals
                else {
                    return nil
                }
                let reference = ScopedReference<AccountUnit>(spaceID: read.ledger.spaceID, id: unit.id)
                let signed: ExactQuantity?
                let liability: Bool
                let signKnown: Bool
                if case .anchored(let value) = balances[reference] {
                    signed = try context.converted(value)
                    liability = value.isNegative || (value.isZero && account.type == .credit)
                    signKnown = true
                } else {
                    signed = nil
                    liability = account.type == .credit
                    signKnown = false
                }
                return .init(
                    id: "unit:\(unit.id.rawValue)", name: account.name, route: .account(unit.id),
                    signed: signed, assumedLiability: liability, signKnown: signKnown,
                    isEstimated: unit.currency != context.reportingCurrency)
            }
    }

    private static func holdings(
        read: FinancialEngineRead, query: NativeOverviewQuery, context: FinancialCalculationContext
    ) throws -> (rows: [NativeOverviewCapitalRow], quantities: [EntityID<AssetPosition>: ExactRational]) {
        let assets = Dictionary(uniqueKeysWithValues: read.ledger.capital.assets.map { ($0.asset.id, $0) })
        var rows: [NativeOverviewCapitalRow] = []
        var quantities: [EntityID<AssetPosition>: ExactRational] = [:]
        // A holding left out of net worth keeps its records but adds no row.
        for plan in read.ledger.capital.holdings
        where plan.position.metadata.state.hasFinancialEffect && plan.position.includedInNetWorth {
            guard let asset = assets[plan.position.asset.id] else {
                throw DomainValidationError.missingReference("overview asset")
            }
            guard plan.position.basis.asOf <= context.cutoff else {
                rows.append(
                    .init(
                        id: "holding:\(plan.position.id.rawValue)", name: asset.asset.definition.name,
                        route: .holding(plan.position.id), signed: nil, gap: .notOpened))
                continue
            }
            let holding = try AssetPositionRun.evaluate(
                plan.holdingInput(
                    asset: asset, assets: read.ledger.capital.assets, events: read.ledger.events,
                    units: read.ledger.units),
                context: context, currentBasis: read.basis)
            var value: ExactQuantity?
            var estimated = false
            var name = asset.asset.definition.name
            var gap: NativeOverviewPosition.Gap?
            if let position = holding.value {
                // After a conversion the holding is of the target asset, which names and prices it.
                let asset = position.pricedAsset(source: asset, assets: read.ledger.capital.assets)
                name = asset.asset.definition.name
                quantities[plan.position.id] = try ExactRational(position.quantity).multiplied(
                    by: ExactRational(position.ownership))
                let selected = asset.selectedQuote.flatMap { selected in asset.quotes.first { $0.id == selected.id } }
                let explicit = selected.flatMap { $0.basis.financialDate <= context.cutoff ? asset.selectedQuote : nil }
                let policy = try ValuationQuotePolicy(
                    asOfInstant: quoteInstant(query: query, cutoff: context.cutoff),
                    maximumAgeBySource: asset.maximumAgeBySource,
                    explicitQuote: explicit)
                let valuation = try ValuationEngine.evaluate(
                    holding: position, quotes: asset.selectedQuote == nil ? [] : asset.quotes, policy: policy,
                    context: context, currentBasis: read.basis)
                value = valuation.value?.reportingValue
                // A valuation with no reporting value has a price and lacks only the rate.
                if value == nil { gap = valuation.value == nil ? .price : .rate }
                if let result = valuation.value, case .money(let originalCurrency) = result.originalValue.unit {
                    estimated = originalCurrency != context.reportingCurrency
                }
            }
            rows.append(
                .init(
                    id: "holding:\(plan.position.id.rawValue)", name: name,
                    route: .holding(plan.position.id), signed: value, isEstimated: estimated, gap: gap))
        }
        return (rows, quantities)
    }

    /// A position counts from its first valuation. A position that names a row already counted adds nothing when both
    /// state one value; when they differ, the value is unknown instead of a guess between them.
    private static func noncash(
        read: FinancialEngineRead, context: FinancialCalculationContext, rows: inout [NativeOverviewCapitalRow]
    ) throws -> [EntityID<NoncashPosition>: ExactQuantity] {
        var values: [EntityID<NoncashPosition>: ExactQuantity] = [:]
        for position in read.ledger.capital.noncash where position.metadata.state.hasFinancialEffect {
            let definition = position.definition
            guard definition.includedInNetWorth, let owned = try position.ownedValue(asOf: context.cutoff) else {
                continue
            }
            values[position.id] = owned
            let liability = definition.direction == .liability
            let converted = try convert(owned, context: context)
            let signed = try converted.map { try liability ? $0.scaled(by: .one.negated()) : $0 }
            var identity = "noncash:\(position.id.rawValue)"
            var value = signed
            if let named = definition.economicIdentity {
                if let row = rows.first(where: { $0.id == named }) {
                    if row.signed == signed, signed != nil { continue }
                    value = nil
                } else {
                    identity = named
                }
            }
            rows.append(
                .init(
                    id: identity, name: definition.name, route: .noncash(position.id), signed: value,
                    assumedLiability: liability,
                    isEstimated: position.valuation(asOf: context.cutoff)?.value.currency != context.reportingCurrency))
        }
        return values
    }

    private static func convert(_ value: ExactQuantity, context: FinancialCalculationContext) throws -> ExactQuantity? {
        guard case .money(let currency) = value.unit else { throw DomainValidationError.currencyMismatch }
        return try context.converted(Money(.one, currency: currency))?.scaled(by: value.value)
    }

    /// A past cutoff judges quote age at the end of its own day. Today's instant would make every past provider
    /// quote stale.
    private static func quoteInstant(query: NativeOverviewQuery, cutoff: FinancialDate) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = query.timeZone
        let next = try cutoff.adding(days: 1)
        guard let end = calendar.date(from: DateComponents(year: next.year, month: next.month, day: next.day)) else {
            throw DomainValidationError.invalidValue("overview cutoff instant")
        }
        return min(query.valuationInstant, end)
    }
}
