import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct FigureEntry {
    let figure: NativeFigure
    let money: ExactRational?
    var estimated = false
    var phrase = false

    init(_ figure: NativeFigure, money: ExactRational?, estimated: Bool = false, phrase: Bool = false) {
        self.figure = figure
        self.money = money
        self.estimated = estimated
        self.phrase = phrase
    }

    init(
        hours: ExactRational?, money: ExactRational?, as meaning: NativeFigure.Meaning, estimated: Bool = false,
        phrase: Bool = false
    ) {
        self.init(NativeFigure(.hours(hours), as: meaning), money: money, estimated: estimated, phrase: phrase)
    }

    init(
        _ money: Money, on day: FinancialDate, as meaning: NativeFigure.Meaning, estimated: Bool = false,
        phrase: Bool = false
    ) {
        self.init(
            NativeFigure(.dated(money, day), as: meaning), money: ExactRational(money.amount), estimated: estimated,
            phrase: phrase)
    }

    static func sign(of amounts: [ExactRational]) -> ExactRational? {
        if amounts.allSatisfy(\.isZero) { return .zero }
        if amounts.allSatisfy({ !$0.isNegative }) { return .one }
        if amounts.allSatisfy({ !$0.isPositive }) { return NativeLifeTime.difference(.zero, .one) }
        return nil
    }
}

struct FigureState {
    let time: ExactRational?
    let money: ExactRational?
}

public struct FigureWords: Hashable, Sendable {
    public let shown: String
    public let spoken: String
}

public struct FigureTime: Hashable, Sendable {
    public let shown: String
    public let spoken: String
    public let long: String
    public let ofYourLife: String
    public let phrase: FigureWords
    public let life: FigureWords
    public let limit: FigureWords
    let hours: ExactRational
    let isZero: Bool

    var text: (shown: String, spoken: String) { (shown, spoken) }

    fileprivate init(_ value: NativeLifeTimeValue, _ entry: FigureEntry, _ text: Localizer) {
        let zero = ExactRational(value.number).isZero
        let mark = entry.estimated && !zero
        let form = text.figure(value, as: entry.figure.meaning)
        let words = { (plain: String) in
            FigureWords(
                shown: (mark ? "\u{2248}\u{00A0}" : "") + plain, spoken: mark ? text("life.about \(plain)") : plain)
        }
        if mark, entry.figure.meaning == .income {
            spoken = text("equivalent of \(words(text.long(value, signed: true)).spoken)")
        } else if mark {
            spoken = entry.phrase ? words(form.spoken).spoken : text("About \(form.spoken)")
        } else {
            spoken = form.spoken
        }
        shown = (mark ? "\u{2248}\u{00A0}" : "") + form.shown
        long = text.long(value)
        ofYourLife = text.ofYourLife(value)
        phrase = words(long)
        life = words(ofYourLife)
        limit = words(text.limit(value))
        hours = value.hours
        isZero = zero
    }
}

struct FigureBlock {
    var entries: [FigureEntry]
    var states: [FigureState] = []
}

protocol FigureModel {}

extension NativeLifeTimeFlow: FigureModel {}
extension NativeBudgetTime: FigureModel {}
extension NativeCapTime: FigureModel {}

struct FigureRenderer: Hashable, Sendable {
    private let selected: Bool
    private let lifeTime: NativeLifeTime?
    private let hidden: Bool
    let locale: Locale

    init(selected: Bool, lifeTime: NativeLifeTime?, hidden: Bool, locale: Locale) {
        self.selected = selected
        self.lifeTime = lifeTime
        self.hidden = hidden
        self.locale = locale
    }

    private var available: NativeLifeTime? { hidden ? nil : lifeTime }
    private var basis: NativeLifeTime? { selected ? available : nil }

    var showsTime: Bool { basis != nil }
    var localizer: Localizer { Localizer(locale: locale) }
    var hasBasis: Bool { lifeTime != nil }
    var inMoney: FigureRenderer { FigureRenderer(selected: false, lifeTime: lifeTime, hidden: hidden, locale: locale) }

    var modelBasis: NativeLifeTime? { basis }

    func measure<Model: FigureModel>(_ build: (NativeLifeTime) -> Model?) -> Model? { basis.flatMap(build) }

    func measureLife<Model: FigureModel>(_ build: (NativeLifeTime) -> Model?) -> Model? { available.flatMap(build) }

    func block(_ build: (NativeLifeTime) -> FigureBlock?) -> [FigureTime]? {
        guard let basis, let block = build(basis) else { return nil }
        return Self.times(block.entries, states: block.states, in: basis, text: localizer)
    }

    func lifeBlock(_ build: (NativeLifeTime) -> FigureBlock?) -> [FigureTime]? {
        guard let available, let block = build(available) else { return nil }
        return Self.times(block.entries, states: block.states, in: available, text: localizer)
    }

    func times(_ entries: [FigureEntry], states: [FigureState] = []) -> [FigureTime]? {
        guard let basis else { return nil }
        return Self.times(entries, states: states, in: basis, text: Localizer(locale: locale))
    }

    func texts(_ entries: [FigureEntry], states: [FigureState] = []) -> [(shown: String, spoken: String)]? {
        times(entries, states: states)?.map(\.text)
    }

    func text(_ entry: FigureEntry, states: [FigureState] = []) -> (shown: String, spoken: String)? {
        texts([entry], states: states)?.first
    }

    func text(
        _ money: Money, on day: FinancialDate?, as meaning: NativeFigure.Meaning, estimated: Bool = false,
        phrase: Bool = false
    ) -> (shown: String, spoken: String)? {
        day.flatMap { text(FigureEntry(money, on: $0, as: meaning, estimated: estimated, phrase: phrase)) }
    }

    func plot(_ entries: [FigureEntry]) -> [(hours: Double, time: FigureTime)]? {
        guard !entries.isEmpty else { return showsTime ? [] : nil }
        guard let times = times(entries) else { return nil }
        let hours = times.compactMap { OverviewChartGeometry.number($0.hours) }
        guard hours.count == times.count else { return nil }
        return zip(hours, times).map { (hours: $0, time: $1) }
    }

    func lifeTimes(_ entries: [FigureEntry]) -> [FigureTime]? {
        guard let available else { return nil }
        return Self.times(entries, states: [], in: available, text: localizer)
    }

    func life(_ entry: FigureEntry) -> FigureWords? { lifeTimes([entry])?.first?.life }

    func lifeRecord(of event: LedgerEvent, refunds: NativeLifeTimeRefunds) throws -> NativeLifeTimeRecord? {
        guard let available else { return nil }
        return try NativeLifeTimeRecord(event: event, time: available, refunds: refunds)
    }

    func life(hours: ExactRational?) -> String? {
        guard !hidden, let value = NativeLifeTimeValue.shown(hours) else { return nil }
        return localizer.ofYourLife(value)
    }

    func life(_ money: Money, at rate: MoneyTimeRate) -> String? {
        life(hours: rate.shownTime(for: money)?.hours)
    }

    static func order(_ times: [FigureTime]) throws -> [Int] {
        try times.indices.sorted { left, right in
            let order = try times[left].hours.compared(to: times[right].hours)
            return order == .orderedSame ? left < right : order == .orderedDescending
        }
    }

    func ranked(
        _ categories: [NativeOverviewCategory], by hours: (NativeLifeTime) -> [ExactRational?]?
    ) -> [(category: NativeOverviewCategory, time: FigureTime)]? {
        guard let basis, let hours = hours(basis) else { return nil }
        return ranked(categories, hours: hours)
    }

    func ranked(
        _ categories: [NativeOverviewCategory], hours: [ExactRational?]
    ) -> [(category: NativeOverviewCategory, time: FigureTime)]? {
        guard basis != nil, categories.count == hours.count, categories.allSatisfy(\.complete) else { return nil }
        guard !categories.isEmpty else { return [] }
        let entries = zip(categories, hours).map {
            FigureEntry(hours: $1, money: $0.amount.value, as: .level, estimated: $0.isEstimated)
        }
        guard let times = times(entries) else { return nil }
        let order = NativeOverviewCategory.inTime(categories, hours: times.map(\.hours))
        var left = Array(zip(categories, times))
        return order.compactMap { item in
            let same = { (category: NativeOverviewCategory) in
                category.categoryID == item.category.categoryID && category.isOther == item.category.isOther
            }
            guard let index = left.firstIndex(where: { same($0.0) }) else { return nil }
            return (item.category, left.remove(at: index).1)
        }
    }

    func spending(
        _ reports: NativeLifeTimeReportParts..., money: ExactQuantity?, estimated: Bool = false
    ) -> (shown: String, spoken: String)? {
        guard let basis else { return nil }
        let hours = reports.reduce(ExactRational?.some(.zero)) { NativeLifeTime.sum($0, basis.expense($1)?.expense) }
        return text(FigureEntry(hours: hours, money: money?.value, as: .level, estimated: estimated))
    }

    func spending(
        _ rows: [(life: NativeLifeTimeReportParts, money: ExactQuantity?, estimated: Bool)]
    ) -> [FigureTime]? {
        guard let basis, !rows.isEmpty else { return nil }
        return times(
            rows.map {
                FigureEntry(
                    hours: basis.expense($0.life)?.expense, money: $0.money?.value, as: .level, estimated: $0.estimated)
            })
    }

    private static func times(
        _ entries: [FigureEntry], states: [FigureState], in basis: NativeLifeTime, text: Localizer
    ) -> [FigureTime]? {
        guard !entries.isEmpty, states.allSatisfy({ NativeLifeTime.follows($0.time, $0.money) != nil })
        else { return nil }
        var times: [FigureTime] = []
        for entry in entries {
            guard let value = entry.figure.time(in: basis), NativeLifeTime.follows(value.hours, entry.money) != nil
            else { return nil }
            let time = FigureTime(value, entry, text)
            if time.isZero, entry.money.map({ !$0.isZero }) ?? false { return nil }
            times.append(time)
        }
        return times
    }
}

@propertyWrapper
struct Figures: DynamicProperty {
    @Environment(\.lifeTimeUnit) private var selected
    @Environment(\.nativeLifeTime) private var lifeTime
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.locale) private var locale

    var wrappedValue: FigureRenderer {
        FigureRenderer(selected: selected, lifeTime: lifeTime, hidden: hidden, locale: locale)
    }
}

struct NativeChartTimeAxis: Hashable {
    let unit: NativeLifeTimeUnit

    init(largest hours: [Double]) {
        let size = hours.map(abs).max() ?? 0
        let exact = Self.decimal(size).flatMap { ExactDecimal(exactly: "\($0)") }.map { ExactRational($0) }
        unit = NativeLifeTimeValue.shown(exact)?.unit ?? .hours
    }

    func plotted(_ hours: Double) -> Double {
        switch unit {
        case .minutes: hours * 60
        case .hours: hours
        case .days: hours / 24
        }
    }

    func label(_ plotted: Double, locale: Locale) -> String {
        var value = Self.decimal(plotted) ?? .zero
        var rounded = Decimal()
        NSDecimalRound(&rounded, &value, unit == .minutes ? 0 : 1, .bankers)
        return Localizer(locale: locale).short(rounded, unit: unit)
    }

    func unitName(locale: Locale) -> String {
        let text = Localizer(locale: locale)
        switch unit {
        case .minutes: return text("Minutes")
        case .hours: return text("Hours")
        case .days: return text("Days")
        }
    }

    private static func decimal(_ value: Double) -> Decimal? {
        value.isFinite ? Decimal(string: String(value), locale: Locale(identifier: "en_US_POSIX")) : nil
    }
}

extension Localizer {
    fileprivate func short(_ value: NativeLifeTimeValue, signed: Bool = false) -> String {
        short(value.number.decimalValue, unit: value.unit, signed: signed)
    }

    fileprivate func short(_ decimal: Decimal, unit: NativeLifeTimeUnit, signed: Bool = false) -> String {
        let style = Decimal.FormatStyle.number.locale(locale).precision(.fractionLength(0...1))
        let digits = decimal.formatted(style).replacingOccurrences(of: "-", with: "\u{2212}")
        let number = (signed && decimal > 0 ? "+" : "") + digits
        switch unit {
        case .minutes: return self("\(number) min")
        case .hours: return self("\(number) h")
        case .days: return self("\(number) d")
        }
    }

    fileprivate func long(_ value: NativeLifeTimeValue, signed: Bool = false) -> String {
        counted(
            value, signed: signed, fraction: { self("life.hours.fraction \($0)") },
            days: { self("life.days.fraction \($0)") },
            whole: { count in
                switch value.unit {
                case .minutes: self("\(count) minutes")
                case .hours: self("\(count) hours")
                case .days: self("\(count) days")
                }
            })
    }

    fileprivate func limit(_ value: NativeLifeTimeValue) -> String {
        counted(
            value, fraction: { self("life.limit.hours.fraction \($0)") },
            days: { self("life.limit.days.fraction \($0)") },
            whole: { count in
                switch value.unit {
                case .minutes: self("life.limit.minutes \(count)")
                case .hours: self("life.limit.hours \(count)")
                case .days: self("life.limit.days \(count)")
                }
            })
    }

    fileprivate func ofYourLife(_ value: NativeLifeTimeValue) -> String {
        counted(
            value, fraction: { self("\($0) hours of your life") }, days: { self("\($0) days of your life") },
            whole: { count in
                switch value.unit {
                case .minutes: self("\(count) minutes of your life")
                case .hours: self("\(count) hours of your life")
                case .days: self("\(count) days of your life")
                }
            })
    }

    fileprivate func figure(
        _ value: NativeLifeTimeValue, as meaning: NativeFigure.Meaning
    ) -> (shown: String, spoken: String) {
        switch meaning {
        case .cost:
            let minus = "\u{2212}"
            return (
                short(value).replacingOccurrences(of: minus, with: ""),
                long(value).replacingOccurrences(of: minus, with: "")
            )
        case .income where ExactRational(value.number).isZero:
            return (short(value), long(value))
        case .income:
            return (
                self("equivalent of \(short(value, signed: true))"),
                self("equivalent of \(long(value, signed: true))")
            )
        case .change:
            return (short(value, signed: true), long(value, signed: true))
        case .level:
            return (short(value), long(value))
        }
    }

    private func counted(
        _ value: NativeLifeTimeValue, signed: Bool = false, fraction: (String) -> String, days: (String) -> String,
        whole: (Int) -> String
    ) -> String {
        let decimal = value.number.decimalValue
        let magnitude = decimal.magnitude
        let count = NSDecimalNumber(decimal: magnitude).intValue
        let sign = decimal < 0 ? "\u{2212}" : signed && decimal > 0 ? "+" : ""
        guard Decimal(count) == magnitude else {
            let number = magnitude.formatted(.number.locale(locale).precision(.fractionLength(0...1)))
            return sign + (value.unit == .days ? days(number) : fraction(number))
        }
        return sign + whole(count)
    }
}
