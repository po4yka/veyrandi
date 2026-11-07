import Foundation
public import VeyrandiCore

/// One place on the map. `total` is `nil` when a record of the place has no accepted value.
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
    /// The largest category of the place. `nil` when no record of it has one.
    public let category: LeadingCategory?
    /// Records of the place also have another category, so the card says "Mostly".
    public let hasOtherCategories: Bool
    public let events: [EntityID<LedgerEvent>]
}

/// The expense of one reason why records are not on the map.
public struct NativePlacesUnmapped: Hashable, Sendable {
    public var isEmpty: Bool { count < 1 }

    public let events: [EntityID<LedgerEvent>]
    public let total: ExactQuantity?
    public let isEstimated: Bool
    public var count: Int { events.count }
}

public struct NativePlacesFilterOption<Value: Hashable & Sendable>: Hashable, Sendable, Identifiable {
    public let id: EntityID<Value>
    public let name: String
}

/// The places report of one Analytics scope. The places and Not on the map add up to the expense of the scope.
public struct NativePlacesReport: Hashable, Sendable {
    public let covered: FinancialDateRange
    public let places: [NativePlaceRow]
    /// The part of the expense spent at the places on the map.
    public let total: ExactQuantity?
    public let isEstimated: Bool
    public let noPlace: NativePlacesUnmapped
    public let noMapPosition: NativePlacesUnmapped
    /// The expense of the scope: the places and both reasons of Not on the map.
    public let expense: ExactQuantity?
    public let usesConversion: Bool
    public let status: NativeAnalyticsStatus
    /// The accounts and categories with expense in the scope, and the selected filter when another period has none.
    public let filterAccounts: [NativePlacesFilterOption<Account>]
    public let filterCategories: [NativePlacesFilterOption<VeyrandiCore.Category>]
    public let gaps: [String]

    public var notOnMapCount: Int { noPlace.count + noMapPosition.count }
    public var notOnMapEvents: [EntityID<LedgerEvent>] { noPlace.events + noMapPosition.events }
}

extension NativePlacesReport {
    /// The report for hidden mode: every place has one neutral name and no address or category, and the newest record
    /// comes first, because the usual order ranks the places by spending. The positions stay on the map.
    public func hidingPlaces(named name: String) -> NativePlacesReport {
        let neutral = places.map {
            NativePlaceRow(
                id: $0.id, name: name, address: nil, location: $0.location, total: $0.total,
                isEstimated: $0.isEstimated, recordCount: $0.recordCount, latestRecord: $0.latestRecord,
                category: nil, hasOtherCategories: false, events: $0.events)
        }
        return .init(
            covered: covered,
            places: neutral.sorted {
                ($0.latestRecord, $0.id.rawValue.uuidString) > ($1.latestRecord, $1.id.rawValue.uuidString)
            },
            total: total, isEstimated: isEstimated, noPlace: noPlace, noMapPosition: noMapPosition, expense: expense,
            usesConversion: usesConversion, status: status, filterAccounts: [], filterCategories: [], gaps: gaps)
    }
}

public enum NativePlacesProjection {
    /// `places` is the place store of the space. A record of a place that it does not hold counts as No map position.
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
            guard let place = known[reference.id], let location = place.location else {
                withoutPosition += spending
                continue
            }
            rows.append(
                try row(group, place: place, location: location, categories: stored, currency: input.reportingCurrency))
        }
        let sorted = try rows.sorted(by: order)
        let spending = report.rows.filter(isSpending)
        let onMap = spending.filter { row in row.place.map { known[$0.id]?.location != nil } ?? false }
        let unit = report.totals.expenses.unit
        return try .init(
            covered: covered, places: sorted,
            total: netSpending(onMap, unit: unit),
            isEstimated: isEstimated(onMap, unit: unit, currency: input.reportingCurrency),
            noPlace: unmapped(withoutPlace, unit: unit, currency: input.reportingCurrency),
            noMapPosition: unmapped(withoutPosition, unit: unit, currency: input.reportingCurrency),
            expense: netSpending(spending, unit: unit),
            usesConversion: NativeOverviewQualification.usesConversion(spending, currency: input.reportingCurrency),
            status: input.scope.status(today: input.today),
            filterAccounts: accountOptions(scope, selected: input.filter.account, book: book),
            filterCategories: categoryOptions(scope, selected: input.filter.category, names: names),
            gaps: scoped.gaps)
    }

    private static func report(
        _ input: NativeAnalyticsInput, covered: FinancialDateRange, selection: FinancialReportSelection
    ) throws -> FinancialCalculationResult<FinancialReport> {
        try NativeFinancialReport.calculate(
            read: input.read, query: .init(period: covered, selection: selection),
            cutoff: max(input.today, covered.end), reportingCurrency: input.reportingCurrency, rates: input.rates)
    }

    private static func isSpending(_ row: FinancialReportRow) -> Bool { row.expense || row.refund }

    private static func row(
        _ group: FinancialReportGroup, place: Place, location: GeoLocation,
        categories stored: [EntityID<VeyrandiCore.Category>: VeyrandiCore.Category], currency: Currency
    ) throws -> NativePlaceRow {
        let spending = group.rows.filter(isSpending)
        guard let latest = spending.map(\.date).max() else { throw DomainValidationError.invalidState("place row") }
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
            category: leading, hasOtherCategories: Set(spending.map(\.category?.id)).count > 1, events: events)
    }

    /// The categories of a place, largest net expense first, then by identity for a stable order.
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
        // A place with an unknown total sorts after the places with a known one; identity keeps the order stable.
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

    /// The net expense of rows whose values are known. Rows with no accepted value add nothing here.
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
        _ rows: [FinancialReportRow], unit: NumericUnit, currency: Currency
    ) throws -> NativePlacesUnmapped {
        try .init(
            events: NativeOverviewReportProjection.sources(rows), total: netSpending(rows, unit: unit),
            isEstimated: isEstimated(rows, unit: unit, currency: currency))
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
