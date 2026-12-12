import Foundation
import VeyrandiCore

enum NativeOverviewReportProjection {
    static func categories(report: FinancialReport, book: LedgerBook) throws -> [NativeOverviewCategory] {
        guard report.read.source.context.basis.spaceID == book.spaceID,
            report.read.source.context.basis.storeGeneration == book.generation, report.read.source.ledger == book
        else { throw DomainValidationError.conflict }
        let groups = try report.grouped(by: .category).filter { group in
            group.rows.contains { $0.expense || $0.refund }
        }.sorted {
            let order = try $0.netSpending.value.compared(to: $1.netSpending.value)
            return order == .orderedSame ? key($0) < key($1) : order == .orderedDescending
        }
        let complete = groups.allSatisfy { group in
            group.rows.allSatisfy { !($0.expense || $0.refund) || $0.value != nil }
        }
        let weights = groups.map(\.netSpending.value)
        let compact = try complete ? NativeOverviewShares.allocate(weights, scale: 0) : nil
        let full = try complete ? NativeOverviewShares.allocate(weights, scale: 2) : nil
        let total = try weights.reduce(ExactRational.zero) { try $0.adding($1) }
        let canShare = compact != nil && total.isPositive
        let names = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0.name) })
        let stored = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0) })
        return try groups.indices.map { index in
            let group = groups[index]
            let category: EntityID<VeyrandiCore.Category>?
            if case .category(let value) = group.key { category = value?.id } else { category = nil }
            return try .init(
                categoryID: category, isOther: false, name: category.flatMap { names[$0] }, amount: group.netSpending,
                share: canShare ? group.netSpending.value.divided(by: total) : nil,
                percent: full?[index], compactPercent: compact?[index],
                eventIDs: sources(group.rows.filter { $0.expense || $0.refund }),
                complete: group.rows.allSatisfy { !($0.expense || $0.refund) || $0.value != nil },
                isEstimated: NativeOverviewQualification.usesConversion(
                    group.rows.filter { $0.expense || $0.refund },
                    currency: report.read.source.context.reportingCurrency)
                    || NativeOverviewQualification.wasRounded(group.netSpending),
                icon: category.flatMap { stored[$0]?.icon }, color: category.flatMap { stored[$0]?.color })
        }
    }

    private static func key(_ group: FinancialReportGroup) -> String {
        if case .category(let value) = group.key { return value?.id.rawValue.uuidString ?? "" }
        return ""
    }

    static func sources(_ rows: [FinancialReportRow]) -> [EntityID<LedgerEvent>] {
        Set(rows.map { $0.event.id }).sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }
    }
}

extension NativeOverviewReportProjection {
    static func days(
        report: FinancialReport, period: FinancialDateRange, today: FinancialDate
    ) throws -> [NativeOverviewDay] {
        let byDate = Dictionary(
            uniqueKeysWithValues: try report.grouped(by: .day).compactMap { group in
                if case .day(let day) = group.key { return (day, group) }
                return nil
            })
        let zero = ExactQuantity(value: .zero, unit: report.totals.expenses.unit)
        let refunds = NativeLifeTimeRefunds(events: report.read.source.ledger.events)
        let imported: Set<EntityID<LedgerEvent>> =
            report.holdsImported
            ? Set(report.read.source.ledger.events.filter { $0.origin?.imported != nil }.map(\.id)) : []
        return try (0...period.start.days(to: period.end)).map { offset in
            let day = try period.start.adding(days: offset)
            let group = byDate[day]
            let relevant = group?.rows.filter { $0.income || $0.expense || $0.refund } ?? []
            return try .init(
                date: day, income: group?.income ?? zero, expense: group?.expenses ?? zero,
                netSpending: group?.netSpending ?? zero, eventIDs: sources(relevant), canSelect: day <= today,
                complete: relevant.allSatisfy { $0.value != nil },
                expenseEstimated: relevant.contains {
                    ($0.expense || $0.refund) && $0.original.currency != report.read.source.context.reportingCurrency
                } || NativeOverviewQualification.wasRounded(group?.netSpending ?? zero),
                incomeEstimated: relevant.contains {
                    $0.income && $0.original.currency != report.read.source.context.reportingCurrency
                } || NativeOverviewQualification.wasRounded(group?.income ?? zero),
                holdsImported: relevant.contains { ($0.expense || $0.refund) && imported.contains($0.event.id) },
                life: NativeLifeTimeReportParts(rows: relevant, refunds: refunds)
            )
        }
    }

    static func week(read: FinancialEngineRead, query: NativeOverviewQuery) throws -> NativeOverviewWeek {
        let anchor = query.period.start > query.today ? query.period.end : min(query.period.end, query.today)
        let monday = try FinancialDate(year: 1970, month: 1, day: 5)
        let weekday = (monday.days(to: anchor) % 7 + 7) % 7 + 1
        let start = try anchor.adding(days: -((weekday - query.firstWeekday + 7) % 7))
        let period = try FinancialDateRange(start: start, end: min(start.adding(days: 6), query.period.end))
        let coveredEnd = min(period.end, query.today)
        let comparedEnd = max(start, coveredEnd)
        let previous = try FinancialDateRange(start: start.adding(days: -7), end: comparedEnd.adding(days: -7))
        let selected = try NativeOverviewProjection.report(read: read, query: query, period: period)
        let old = try NativeOverviewProjection.report(read: read, query: query, period: previous)
        guard let current = selected.value, let last = old.value else {
            throw DomainValidationError.invalidState("overview week report")
        }
        let total = coveredEnd >= start && current.flowTotalsComplete ? current.totals.netSpending : nil
        let prior = coveredEnd >= start && last.flowTotalsComplete ? last.totals.netSpending : nil
        return try .init(
            period: period, comparisonPeriod: previous, total: total, previousTotal: prior,
            change: total.flatMap { value in try prior.map { try value.subtracting($0) } },
            days: days(report: current, period: period, today: query.today),
            categories: categories(report: current, book: read.ledger),
            isEstimated: NativeOverviewQualification.usesConversion(
                (current.rows + last.rows).filter { $0.expense || $0.refund }, currency: query.reportingCurrency)
                || [total, prior].compactMap { $0 }.contains(where: NativeOverviewQualification.wasRounded),
            life: .init(report: current), previousLife: .init(report: last))
    }
}
