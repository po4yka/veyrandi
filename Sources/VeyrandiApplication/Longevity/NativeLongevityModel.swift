public import Foundation
public import VeyrandiCore

public enum NativeLongevityInvalid: Hashable, Sendable {
    case country
    case birthYear
    case choice
}

public enum NativeLifeTableCheck: Hashable, Sendable {
    case checking
    case updated(Int)
    case current
    case failed
}

public struct NativeLongevityCount: Hashable, Sendable {
    public let days: Int
    public let calculated: FinancialDate
    public let lowYears: Int
    public let medianYears: Int
    public let highYears: Int
}

public struct NativeLongevityModel: Sendable {
    public enum Storage: Sendable, Equatable {
        case missing, loaded, unavailable
    }

    public private(set) var storage: Storage = .unavailable
    private var saved: NativeLongevityRecord?
    public var record: NativeLongevityRecord { saved ?? NativeLongevityRecord() }
    public private(set) var saveFailed = false
    public private(set) var tables: NativeLifeTables
    public let models: [LongevityModel]
    public let healthy: NativeHealthyYears?
    public let timeUse: NativeTimeUse?
    public let averagePay: NativeAveragePayTable?
    private let locateStore: @Sendable () -> NativeLongevityStore?
    private var store: NativeLongevityStore?

    public init(
        store: NativeLongevityStore, tables: NativeLifeTables, models: [LongevityModel] = [],
        healthy: NativeHealthyYears? = nil, timeUse: NativeTimeUse? = nil, averagePay: NativeAveragePayTable? = nil
    ) {
        self.init(
            locateStore: { store }, tables: tables, models: models, healthy: healthy, timeUse: timeUse,
            averagePay: averagePay)
    }

    public init(
        locateStore: @escaping @Sendable () -> NativeLongevityStore?, tables: NativeLifeTables,
        models: [LongevityModel] = [], healthy: NativeHealthyYears? = nil, timeUse: NativeTimeUse? = nil,
        averagePay: NativeAveragePayTable? = nil
    ) {
        self.locateStore = locateStore
        self.tables = tables
        self.models = models
        self.healthy = healthy
        self.timeUse = timeUse
        self.averagePay = averagePay
        reload()
    }

    public mutating func reload() {
        do {
            if store == nil { store = locateStore() }
            guard let store else { throw CocoaError(.fileReadUnknown) }
            tables = Self.withSnapshot(tables, store: store)
            saved = try store.load()
            storage = saved == nil ? .missing : .loaded
            saveFailed = false
        } catch {
            NativeFailureLog.record("life-time profile load", error)
            storage = .unavailable
        }
    }

    public var profile: LongevityProfile? { record.profileValue }

    public func estimate(on date: FinancialDate) -> Result<LongevityEstimate, LongevityGap> {
        estimate(for: record.profileValue, on: date)
    }

    public func healthyYears(on date: FinancialDate) -> Result<HealthyYears, HealthyYearsGap> {
        HealthyYearsEngine.remaining(
            profile: profile, lifeTables: tables.tables, healthyTables: healthy?.tables ?? [], on: date)
    }

    public var base: LifeTimeBase { LifeTimeBase(rawValue: record.base) ?? .allHours }

    public func denominator(
        on date: FinancialDate, personalSleepMinutes: Int?
    ) -> Result<LifeTimeDenominator, TimeUseGap> {
        guard let profile else { return .success(.allHours) }
        return LifeTimeDenominator.resolve(
            base: base, profile: profile, age: profile.age(on: date),
            tables: timeUse?.tables ?? [], personalSleepMinutes: personalSleepMinutes)
    }

    public mutating func setBase(_ base: LifeTimeBase) {
        var next = record
        next.base = base.rawValue
        write(next)
    }

    private func invalid(_ profile: LongevityProfile, on date: FinancialDate) -> NativeLongevityInvalid? {
        guard !profile.country.isEmpty else { return .country }
        let offeredSources = sources(for: profile.country)
        guard offeredSources.isEmpty || offeredSources.contains(profile.source) else { return .choice }
        let offered = choices(for: profile.country, source: profile.source)
        guard offered.isEmpty || offered.contains(profile.choice) else { return .choice }
        let offeredBases = bases(for: profile.country, source: profile.source, choice: profile.choice)
        guard offeredBases.isEmpty || offeredBases.contains(profile.basis) else { return .choice }
        guard (0...LifeTable.maximumEntryAge).contains(profile.age(on: date)) else { return .birthYear }
        return nil
    }

    public mutating func save(_ profile: LongevityProfile, now: Date, zone: TimeZone) -> NativeLongevityInvalid? {
        guard let today = Self.day(now, in: zone) else { return .birthYear }
        if let invalid = invalid(profile, on: today) { return invalid }
        let stored = NativeLongevityRecord.Profile(
            country: profile.country, birthYear: profile.birthYear, choice: profile.choice, source: profile.source,
            basis: profile.basis,
            levels: Dictionary(uniqueKeysWithValues: profile.levels.map { ($0.key.rawValue, $0.value) }))
        var next = record
        if next.profile != stored { next.count = nil }
        next.profile = stored
        next.offerAnswered = true
        write(Self.counted(next, estimate: estimate(for: next.profileValue, on: today), today: today, zone: zone))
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
        next.base = LifeTimeBase.allHours.rawValue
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
        guard storage == .loaded, record.widget || record.reminder != nil, let count else { return nil }
        return .init(
            days: count.days, counted: count.calculated, time: time, widget: record.widget, reminder: record.reminder)
    }

    public mutating func setShowsCount(_ shows: Bool) {
        var next = record
        next.showsCount = shows
        write(next)
    }

    public var offersProfile: Bool { storage != .unavailable && profile == nil && !record.offerAnswered }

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

    public func estimate(
        for profile: LongevityProfile?, on date: FinancialDate
    ) -> Result<LongevityEstimate, LongevityGap> {
        LongevityEngine.estimate(profile: profile, tables: tables.tables, models: models, on: date)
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
            guard let store, storage != .unavailable else { throw CocoaError(.fileWriteUnknown) }
            try store.save(next, replacing: saved)
            saved = next
            storage = .loaded
            saveFailed = false
        } catch {
            NativeFailureLog.record("life-time profile save", error)
            saveFailed = true
            storage = .unavailable
        }
    }
}

extension NativeLongevityModel {
    public func sources(for country: String) -> [LifeTableSource] {
        LongevityEngine.sources(for: country, tables: tables.tables)
    }

    public func choices(for country: String, source: LifeTableSource = .unitedNations) -> [LifeTableChoice] {
        LongevityEngine.choices(for: country, source: source, tables: tables.tables)
    }

    public func bases(for country: String, source: LifeTableSource, choice: LifeTableChoice) -> [LifeTableBasis] {
        LongevityEngine.bases(for: country, source: source, choice: choice, tables: tables.tables)
    }

    public mutating func retrieve(_ release: NativeEurostatRelease, now: Date, zone: TimeZone) -> NativeLifeTableCheck {
        guard let snapshot = release.snapshot, let store else { return .failed }
        let merged = tables.merging(release.tables)
        guard merged.changed > 0 else { return .current }
        do {
            try store.saveSnapshot(snapshot)
        } catch {
            NativeFailureLog.record("life table snapshot save", error)
            return .failed
        }
        tables = merged.tables
        refresh(now: now, zone: zone)
        return .updated(merged.changed)
    }

    private static func withSnapshot(_ tables: NativeLifeTables, store: NativeLongevityStore) -> NativeLifeTables {
        do {
            guard let release = try store.cachedRelease() else { return tables }
            return tables.merging(release.tables).tables
        } catch {
            NativeFailureLog.record("life table snapshot load", error)
            return tables
        }
    }
}
