public import Foundation
public import VeyrandiCore

public enum NativeLongevityInvalid: Hashable, Sendable {
    case country
    case birthYear
    case choice
}

public struct NativeLongevityCount: Hashable, Sendable {
    public let days: Int
    public let calculated: FinancialDate
    public let lowYears: Int
    public let medianYears: Int
    public let highYears: Int
}

public struct NativeLongevityModel: Sendable {
    public private(set) var record: NativeLongevityRecord
    public private(set) var saveFailed = false
    public let tables: NativeLifeTables
    public let models: [LongevityModel]
    public let healthy: NativeHealthyYears?
    private let store: NativeLongevityStore?

    public init(
        store: NativeLongevityStore?, tables: NativeLifeTables, models: [LongevityModel] = [],
        healthy: NativeHealthyYears? = nil
    ) {
        self.store = store
        self.tables = tables
        self.models = models
        self.healthy = healthy
        do {
            record = try store?.load() ?? NativeLongevityRecord()
        } catch {
            NativeFailureLog.record("life-time profile load", error)
            record = NativeLongevityRecord()
        }
    }

    public var profile: LongevityProfile? { Self.profile(of: record) }

    private static func profile(of record: NativeLongevityRecord) -> LongevityProfile? {
        guard let stored = record.profile, let choice = LifeTableChoice(rawValue: stored.choice) else { return nil }
        var levels: [LongevityFactor: String] = [:]
        for (name, level) in stored.levels {
            if let factor = LongevityFactor(rawValue: name) { levels[factor] = level }
        }
        return LongevityProfile(country: stored.country, birthYear: stored.birthYear, choice: choice, levels: levels)
    }

    public func estimate(on date: FinancialDate) -> Result<LongevityEstimate, LongevityGap> {
        estimate(of: record, on: date)
    }

    public func healthyYears(on date: FinancialDate) -> Result<HealthyYears, HealthyYearsGap> {
        HealthyYearsEngine.remaining(
            profile: profile, lifeTables: tables.tables, healthyTables: healthy?.tables ?? [], on: date)
    }

    public func choices(for country: String) -> [LifeTableChoice] {
        LongevityEngine.choices(for: country, tables: tables.tables)
    }

    public func invalid(
        country: String, birthYear: Int, choice: LifeTableChoice, on date: FinancialDate
    ) -> NativeLongevityInvalid? {
        guard !country.isEmpty else { return .country }
        let offered = choices(for: country)
        guard offered.isEmpty || offered.contains(choice) else { return .choice }
        let age = LongevityProfile(country: country, birthYear: birthYear, choice: choice).age(on: date)
        guard (0...LifeTable.maximumEntryAge).contains(age) else { return .birthYear }
        return nil
    }

    public mutating func save(
        country: String, birthYear: Int, choice: LifeTableChoice, now: Date, zone: TimeZone
    ) -> NativeLongevityInvalid? {
        guard let today = Self.day(now, in: zone) else { return .birthYear }
        if let invalid = invalid(country: country, birthYear: birthYear, choice: choice, on: today) { return invalid }
        let profile = NativeLongevityRecord.Profile(country: country, birthYear: birthYear, choice: choice)
        var next = record
        if next.profile != profile { next.count = nil }
        next.profile = profile
        next.offerAnswered = true
        write(Self.counted(next, estimate: estimate(of: next, on: today), today: today, zone: zone))
        return nil
    }

    public mutating func refresh(now: Date, zone: TimeZone) {
        guard record.profile != nil, let today = Self.day(now, in: zone) else { return }
        let next = Self.counted(record, estimate: estimate(on: today), today: today, zone: zone)
        if next != record { write(next) }
    }

    public mutating func delete() {
        var next = record
        next.profile = nil
        next.count = nil
        next.showsCount = true
        next.widget = false
        next.reminder = nil
        write(next)
    }

    public mutating func setWidget(_ enabled: Bool) {
        var next = record
        next.widget = enabled
        write(next)
    }

    public mutating func setReminder(_ schedule: SystemSurfaceLifeTimeSource.Schedule?) {
        var next = record
        next.reminder = schedule
        write(next)
    }

    public func outputs(time: NativeLifeTime?) -> SystemSurfaceLifeTimeSource? {
        guard record.widget || record.reminder != nil, let count else { return nil }
        return .init(
            days: count.days, counted: count.calculated, time: time, widget: record.widget, reminder: record.reminder)
    }

    public mutating func setShowsCount(_ shows: Bool) {
        var next = record
        next.showsCount = shows
        write(next)
    }

    public mutating func answerOffer() {
        var next = record
        next.offerAnswered = true
        write(next)
    }

    public mutating func markOverviewOffered() {
        var next = record
        next.overviewOffered = true
        write(next)
    }

    public var count: NativeLongevityCount? {
        guard let count = record.count,
            let calculated = FinancialDate(checkedYear: count.year, month: count.month, day: count.day)
        else { return nil }
        return NativeLongevityCount(
            days: count.days, calculated: calculated, lowYears: count.lowYears, medianYears: count.medianYears,
            highYears: count.highYears)
    }

    public func remainingDays(now: Date) -> Int? {
        guard let stored = record.count, let count, let zone = DomainTimeZone.zone(for: stored.zone),
            let today = Self.day(now, in: zone)
        else { return nil }
        return LongevityDayCount(days: count.days, calculated: count.calculated).remaining(on: today)
    }

    public static func day(_ instant: Date, in zone: TimeZone) -> FinancialDate? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        return FinancialDate(checkedYear: year, month: month, day: day)
    }

    private func estimate(
        of record: NativeLongevityRecord, on date: FinancialDate
    ) -> Result<LongevityEstimate, LongevityGap> {
        LongevityEngine.estimate(profile: Self.profile(of: record), tables: tables.tables, models: models, on: date)
    }

    private static func counted(
        _ record: NativeLongevityRecord, estimate: Result<LongevityEstimate, LongevityGap>, today: FinancialDate,
        zone: TimeZone
    ) -> NativeLongevityRecord {
        var next = record
        guard case .success(let estimate) = estimate else {
            next.count = nil
            return next
        }
        if let count = next.count, count.version == estimate.table.version { return next }
        next.count = .init(
            days: LongevityDayCount(medianYears: estimate.medianYears, calculated: today).days, year: today.year,
            month: today.month, day: today.day, zone: zone.identifier, version: estimate.table.version,
            lowYears: estimate.lowYears, medianYears: estimate.medianYears, highYears: estimate.highYears)
        return next
    }

    private mutating func write(_ next: NativeLongevityRecord) {
        do {
            try store?.save(next)
            record = next
            saveFailed = false
        } catch {
            NativeFailureLog.record("life-time profile save", error)
            saveFailed = true
        }
    }
}
