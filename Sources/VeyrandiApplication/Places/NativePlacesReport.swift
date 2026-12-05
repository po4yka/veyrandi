import Foundation
public import VeyrandiCore

public struct NativePlaceRow: Hashable, Sendable, Identifiable {
    public struct LeadingCategory: Hashable, Sendable {
        public let id: EntityID<VeyrandiCore.Category>
        public let name: String
        public var color: CategoryColor?
    }

    public let id: EntityID<Place>
    public let name: String
    public let address: String?
    public let location: GeoLocation
    public let total: ExactQuantity?
    public let isEstimated: Bool
    public let recordCount: Int
    public let latestRecord: FinancialDate
    public let category: LeadingCategory?
    public let hasOtherCategories: Bool
    public let events: [EntityID<LedgerEvent>]
    public let life: NativeLifeTimeReportParts
}

public struct NativePlacesUnmapped: Hashable, Sendable {
    public var isEmpty: Bool { count < 1 }

    public let events: [EntityID<LedgerEvent>]
    public let total: ExactQuantity?
    public let isEstimated: Bool
    public let life: NativeLifeTimeReportParts
    public var count: Int { events.count }
}

public struct NativePlacesFilterOption<Value: Hashable & Sendable>: Hashable, Sendable, Identifiable {
    public let id: EntityID<Value>
    public let name: String
}

public struct NativePlacesReport: Hashable, Sendable {
    public let covered: FinancialDateRange
    public let places: [NativePlaceRow]
    public let total: ExactQuantity?
    public let isEstimated: Bool
    public let noPlace: NativePlacesUnmapped
    public let noMapPosition: NativePlacesUnmapped
    public let expense: ExactQuantity?
    public let usesConversion: Bool
    public let status: NativeAnalyticsStatus
    public let filterAccounts: [NativePlacesFilterOption<Account>]
    public let filterCategories: [NativePlacesFilterOption<VeyrandiCore.Category>]
    public let gaps: [String]
    public let life: NativeLifeTimeReportParts

    public var notOnMapCount: Int { noPlace.count + noMapPosition.count }
    public var notOnMapEvents: [EntityID<LedgerEvent>] { noPlace.events + noMapPosition.events }
}

extension NativePlacesReport {
    public func hidingPlaces(named name: String) -> NativePlacesReport {
        let neutral = places.map {
            NativePlaceRow(
                id: $0.id, name: name, address: nil, location: $0.location, total: $0.total,
                isEstimated: $0.isEstimated, recordCount: $0.recordCount, latestRecord: $0.latestRecord,
                category: nil, hasOtherCategories: false, events: $0.events, life: $0.life)
        }
        return .init(
            covered: covered,
            places: neutral.sorted {
                ($0.latestRecord, $0.id.rawValue.uuidString) > ($1.latestRecord, $1.id.rawValue.uuidString)
            },
            total: total, isEstimated: isEstimated, noPlace: noPlace, noMapPosition: noMapPosition, expense: expense,
            usesConversion: usesConversion, status: status, filterAccounts: [], filterCategories: [], gaps: gaps,
            life: life)
    }
}

public enum NativePlacesProjection {
    public static func calculate(_ input: NativeAnalyticsInput, places: [Place]) throws -> NativePlacesReport {
        let covered = try input.scope.covered(today: input.today)
        let book = input.read.ledger
        let selection = input.filter.selection(in: book.spaceID)
        let scoped = try report(input, covered: covered, selection: selection)
        // swiftlint:disable:next empty_count
        let whole = input.filter.count == 0 ? scoped : try report(input, covered: covered, selection: .init())
        guard let report = scoped.value, let scope = whole.value else {
            throw DomainValidationError.invalidState("places report")
        }
        let known = Dictionary(uniqueKeysWithValues: places.map { ($0.id, $0) })
        let names = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0.name) })
        let stored = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0) })
        let refunds = NativeLifeTimeRefunds(events: report.read.source.ledger.events)
        var rows: [NativePlaceRow] = []
        var withoutPosition: [FinancialReportRow] = []
        var withoutPlace: [FinancialReportRow] = []
        for group in try report.grouped(by: .place) {
            let spending = group.rows.filter(isSpending)
            guard !spending.isEmpty, case .place(let reference) = group.key else { continue }
            guard let reference else {
                withoutPlace = spending
                continue
            }
            guard let place = known[reference.id], place.location != nil else {
                withoutPosition += spending
                continue
            }
            rows.append(
                try row(
                    group, place: place, categories: stored, currency: input.reportingCurrency,
                    refunds: refunds))
        }
        let sorted = try rows.sorted(by: order)
        let spending = report.rows.filter(isSpending)
        let onMap = spending.filter { row in row.place.map { known[$0.id]?.location != nil } ?? false }
        let unit = report.totals.expenses.unit
        return try .init(
            covered: covered, places: sorted,
            total: netSpending(onMap, unit: unit),
            isEstimated: isEstimated(onMap, unit: unit, currency: input.reportingCurrency),
            noPlace: unmapped(withoutPlace, unit: unit, currency: input.reportingCurrency, refunds: refunds),
            noMapPosition: unmapped(withoutPosition, unit: unit, currency: input.reportingCurrency, refunds: refunds),
            expense: netSpending(spending, unit: unit),
            usesConversion: NativeOverviewQualification.usesConversion(spending, currency: input.reportingCurrency),
            status: input.scope.status(today: input.today),
            filterAccounts: accountOptions(scope, selected: input.filter.account, book: book),
            filterCategories: categoryOptions(scope, selected: input.filter.category, names: names),
            gaps: scoped.gaps, life: .init(rows: onMap, refunds: refunds))
    }

    private static func report(
        _ input: NativeAnalyticsInput, covered: FinancialDateRange, selection: FinancialReportSelection
    ) throws -> FinancialCalculationResult<FinancialReport> {
        try NativeFinancialReport.calculate(
            read: input.read, query: input.query(covered, selection),
            cutoff: max(input.today, covered.end), reportingCurrency: input.reportingCurrency, rates: input.rates)
    }

    private static func isSpending(_ row: FinancialReportRow) -> Bool { row.expense || row.refund }

    private static func row(
        _ group: FinancialReportGroup, place: Place,
        categories stored: [EntityID<VeyrandiCore.Category>: VeyrandiCore.Category], currency: Currency,
        refunds: NativeLifeTimeRefunds
    ) throws -> NativePlaceRow {
        let spending = group.rows.filter(isSpending)
        guard let location = place.location, let latest = spending.map(\.date).max() else {
            throw DomainValidationError.invalidState("place row")
        }
        let events = NativeOverviewReportProjection.sources(spending)
        let total = spending.allSatisfy { $0.value != nil } ? group.netSpending : nil
        let categories = try categories(spending, unit: group.netSpending.unit)
        let leading = categories.first.flatMap { value in
            stored[value.id].map { NativePlaceRow.LeadingCategory(id: value.id, name: $0.name, color: $0.color) }
        }
        return try .init(
            id: place.id, name: place.name, address: place.address, location: location, total: total,
            isEstimated: NativeOverviewQualification.usesConversion(spending, currency: currency)
                || NativeOverviewQualification.wasRounded(group.netSpending),
            recordCount: events.count,
            latestRecord: latest,
            category: leading, hasOtherCategories: Set(spending.map(\.category?.id)).count > 1, events: events,
            life: .init(rows: spending, refunds: refunds))
    }

    private static func categories(
        _ rows: [FinancialReportRow], unit: NumericUnit
    ) throws -> [(id: EntityID<VeyrandiCore.Category>, total: ExactQuantity)] {
        let grouped = Dictionary(grouping: rows.filter { $0.category != nil }) { $0.category?.id }
        var totals: [(id: EntityID<VeyrandiCore.Category>, total: ExactQuantity)] = []
        for (key, rows) in grouped {
            guard let key else { continue }
            totals.append((key, try knownNet(rows, unit: unit)))
        }
        return try totals.sorted {
            let order = try $0.total.value.compared(to: $1.total.value)
            return order == .orderedSame
                ? $0.id.rawValue.uuidString < $1.id.rawValue.uuidString : order == .orderedDescending
        }
    }

    private static func order(_ first: NativePlaceRow, _ second: NativePlaceRow) throws -> Bool {
        switch (first.total, second.total) {
        case (let left?, let right?):
            let order = try left.value.compared(to: right.value)
            if order != .orderedSame { return order == .orderedDescending }
        case (.some, nil): return true
        case (nil, .some): return false
        case (nil, nil): break
        }
        return first.id.rawValue.uuidString < second.id.rawValue.uuidString
    }

    private static func knownNet(_ rows: [FinancialReportRow], unit: NumericUnit) throws -> ExactQuantity {
        try rows.reduce(ExactQuantity(value: .zero, unit: unit)) { sum, row in
            guard let value = row.value else { return sum }
            return row.refund ? try sum.subtracting(value) : try sum.adding(value)
        }
    }

    private static func netSpending(_ rows: [FinancialReportRow], unit: NumericUnit) throws -> ExactQuantity? {
        rows.allSatisfy({ $0.value != nil }) ? try knownNet(rows, unit: unit) : nil
    }

    private static func isEstimated(
        _ rows: [FinancialReportRow], unit: NumericUnit, currency: Currency
    ) throws -> Bool {
        try NativeOverviewQualification.usesConversion(rows, currency: currency)
            || NativeOverviewQualification.wasRounded(knownNet(rows, unit: unit))
    }

    private static func unmapped(
        _ rows: [FinancialReportRow], unit: NumericUnit, currency: Currency, refunds: NativeLifeTimeRefunds
    ) throws -> NativePlacesUnmapped {
        try .init(
            events: NativeOverviewReportProjection.sources(rows), total: netSpending(rows, unit: unit),
            isEstimated: isEstimated(rows, unit: unit, currency: currency), life: .init(rows: rows, refunds: refunds))
    }

    private static func accountOptions(
        _ report: FinancialReport, selected: EntityID<Account>?, book: LedgerBook
    ) -> [NativePlacesFilterOption<Account>] {
        var used = Set(report.rows.filter(isSpending).flatMap(\.accounts).map(\.id))
        if let selected { used.insert(selected) }
        return book.accounts.filter { used.contains($0.id) }
            .map { .init(id: $0.id, name: $0.name) }
            .sorted { $0.name < $1.name }
    }

    private static func categoryOptions(
        _ report: FinancialReport, selected: EntityID<VeyrandiCore.Category>?,
        names: [EntityID<VeyrandiCore.Category>: String]
    ) -> [NativePlacesFilterOption<VeyrandiCore.Category>] {
        var used = Set(report.rows.filter(isSpending).compactMap(\.category?.id))
        if let selected { used.insert(selected) }
        return used.compactMap { id in names[id].map { .init(id: id, name: $0) } }.sorted { $0.name < $1.name }
    }
}
