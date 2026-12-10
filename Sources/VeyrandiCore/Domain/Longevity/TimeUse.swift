public import Foundation

public enum LifeTimeBase: String, Hashable, Sendable, CaseIterable {
    case allHours
    case wakingHours
    case freeHours
}

public enum TimeUseGap: Error, Hashable, Sendable {
    case ageBelowSurvey
    case noTable
}

public struct TimeUseBand: Hashable, Sendable {
    public let from: Int
    public let sleepMinutes: Int
    public let leisureMinutes: Int

    public init(from: Int, sleepMinutes: Int, leisureMinutes: Int) throws {
        let day = 0...TimeUseTable.minutesPerDay
        guard day.contains(sleepMinutes), day.contains(leisureMinutes), sleepMinutes + leisureMinutes <= day.upperBound
        else { throw DomainValidationError.invalidValue("sleep and leisure minutes inside one day required") }
        self.from = from
        self.sleepMinutes = sleepMinutes
        self.leisureMinutes = leisureMinutes
    }
}

public struct TimeUseTable: Hashable, Sendable {
    public static let minutesPerDay = 1440
    public static let firstAge = 15
    public static let estimateCountry = "estimate"

    public let country: String
    public let choice: LifeTableChoice
    public let source: String
    public let wave: Int
    public let dataset: String
    public let count: Int?
    public let bands: [TimeUseBand]

    public init(
        country: String, choice: LifeTableChoice, source: String, wave: Int, dataset: String, count: Int? = nil,
        bands: [TimeUseBand]
    ) throws {
        guard !country.isEmpty, !source.isEmpty, !dataset.isEmpty, bands.first?.from == Self.firstAge,
            zip(bands, bands.dropFirst()).allSatisfy({ $0.from < $1.from })
        else { throw DomainValidationError.invalidValue("rising age bands from 15 with a source required") }
        guard (country == Self.estimateCountry) == (count.map { $0 > 0 } ?? false) else {
            throw DomainValidationError.invalidValue("a country count only for the estimate entry")
        }
        self.country = country
        self.choice = choice
        self.source = source
        self.wave = wave
        self.dataset = dataset
        self.count = count
        self.bands = bands
    }

    public var isEstimate: Bool { count != nil }

    public func band(at age: Int) -> TimeUseBand {
        bands.last { $0.from <= age } ?? bands[0]
    }
}

public struct LifeTimeDenominator: Hashable, Sendable {
    public static let allHours = LifeTimeDenominator(base: .allHours, table: nil, personalSleepMinutes: nil)

    public let base: LifeTimeBase
    public let table: TimeUseTable?
    public let personalSleepMinutes: Int?

    private init(base: LifeTimeBase, table: TimeUseTable?, personalSleepMinutes: Int?) {
        self.base = base
        self.table = table
        self.personalSleepMinutes = personalSleepMinutes
    }

    public static func resolve(
        base: LifeTimeBase, profile: LongevityProfile, age: Int, tables: [TimeUseTable], personalSleepMinutes: Int?
    ) -> Result<LifeTimeDenominator, TimeUseGap> {
        guard base != .allHours else { return .success(.allHours) }
        guard age >= TimeUseTable.firstAge else { return .failure(.ageBelowSurvey) }
        let table =
            tables.first { $0.country == profile.country && $0.choice == profile.choice }
            ?? tables.first { $0.isEstimate && $0.choice == profile.choice }
        guard let table else { return .failure(.noTable) }
        let sleep =
            base == .wakingHours
            ? personalSleepMinutes.flatMap { (0...TimeUseTable.minutesPerDay).contains($0) ? $0 : nil }
            : nil
        return .success(LifeTimeDenominator(base: base, table: table, personalSleepMinutes: sleep))
    }

    public func minutesPerDay(at age: Int) -> Int {
        guard let table else { return TimeUseTable.minutesPerDay }
        let band = table.band(at: age)
        switch base {
        case .allHours: return TimeUseTable.minutesPerDay
        case .wakingHours: return TimeUseTable.minutesPerDay - (personalSleepMinutes ?? band.sleepMinutes)
        case .freeHours: return band.leisureMinutes
        }
    }

    public func hours(from age: Int, years: ExactDecimal) throws -> ExactRational {
        guard age >= 0, !years.isNegative else {
            throw DomainValidationError.invalidValue("non-negative age and years required")
        }
        var remaining = ExactRational(years)
        var total = ExactRational.zero
        var start = age
        for band in table?.bands ?? [] where band.from > start {
            let span = ExactRational(ExactDecimal(integer: Int64(band.from - start)))
            guard try span.compared(to: remaining) == .orderedAscending else { break }
            total = try total.adding(span.multiplied(by: minutes(at: start)))
            remaining = try remaining.subtracting(span)
            start = band.from
        }
        total = try total.adding(remaining.multiplied(by: minutes(at: start)))
        return try total.multiplied(by: ExactRational(ExactDecimal("6.0875")))
    }

    private func minutes(at age: Int) -> ExactRational {
        ExactRational(ExactDecimal(integer: Int64(minutesPerDay(at: age))))
    }
}

public enum PersonalSleep: Sendable {
    public static let nights = 30
    public static let minimumNights = 14

    public static func meanMinutes(asleep intervals: [DateInterval], now: Date, calendar: Calendar) -> Int? {
        let today = calendar.startOfDay(for: now)
        guard let first = calendar.date(byAdding: .day, value: -nights, to: today) else { return nil }
        var merged: [DateInterval] = []
        for interval in intervals.sorted(by: { $0.start < $1.start }) {
            if let last = merged.last, interval.start <= last.end {
                merged[merged.count - 1] = DateInterval(start: last.start, end: max(last.end, interval.end))
            } else {
                merged.append(interval)
            }
        }
        var perNight: [Date: TimeInterval] = [:]
        for interval in merged {
            let night = calendar.startOfDay(for: interval.end.addingTimeInterval(-12 * 3600))
            guard night >= first, night < today else { continue }
            perNight[night, default: 0] += interval.duration
        }
        guard perNight.count >= minimumNights else { return nil }
        let mean = perNight.values.reduce(0, +) / Double(perNight.count) / 60
        return min(Int(mean.rounded()), TimeUseTable.minutesPerDay)
    }
}
