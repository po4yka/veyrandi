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

struct FigureRenderer {
    let selected: Bool
    let lifeTime: NativeLifeTime?
    let hidden: Bool
    let locale: Locale

    var available: NativeLifeTime? { hidden ? nil : lifeTime }
    var basis: NativeLifeTime? { selected ? available : nil }

    func hours(_ money: Money, on day: FinancialDate?) -> ExactRational? {
        day.flatMap { basis?.value(of: money, on: $0)?.hours }
    }

    func hours(spent parts: [NativeLifeTimePart]?) -> ExactRational? {
        parts.flatMap { basis?.flow($0).expense }
    }

    func values(_ entries: [FigureEntry], states: [FigureState] = []) -> [NativeLifeTimeValue]? {
        guard let basis, !entries.isEmpty,
            states.allSatisfy({ NativeLifeTime.follows($0.time, $0.money) != nil })
        else { return nil }
        var values: [NativeLifeTimeValue] = []
        for entry in entries {
            guard let value = entry.figure.time(in: basis), NativeLifeTime.follows(value.hours, entry.money) != nil
            else { return nil }
            values.append(value)
        }
        return values
    }

    func texts(_ entries: [FigureEntry], states: [FigureState] = []) -> [(shown: String, spoken: String)]? {
        let text = Localizer(locale: locale)
        return values(entries, states: states).map {
            zip($0, entries).map { value, entry in
                text.estimate(text.figure(value, as: entry.figure.meaning), if: entry.estimated, within: entry.phrase)
            }
        }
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

    func ranked(
        _ categories: [NativeOverviewCategory], hours: [ExactRational?]
    ) -> [(category: NativeOverviewCategory, time: NativeLifeTimeValue)]? {
        guard basis != nil, categories.count == hours.count, categories.allSatisfy(\.complete) else { return nil }
        guard !categories.isEmpty else { return [] }
        let entries = zip(categories, hours).map { FigureEntry(hours: $1, money: $0.amount.value, as: .level) }
        guard let values = values(entries) else { return nil }
        let times = Dictionary(zip(values.map(\.hours), values), uniquingKeysWith: { first, _ in first })
        return NativeOverviewCategory.inTime(categories, hours: values.map(\.hours)).compactMap { item in
            times[item.hours].map { (item.category, $0) }
        }
    }

    func spending(
        _ reports: NativeLifeTimeReportParts..., money: ExactQuantity?, estimated: Bool = false
    ) -> (shown: String, spoken: String)? {
        guard let basis else { return nil }
        let hours = reports.reduce(ExactRational?.some(.zero)) { NativeLifeTime.sum($0, basis.expense($1)?.expense) }
        return text(FigureEntry(hours: hours, money: money?.value, as: .level, estimated: estimated))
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

extension FigureRenderer {
    func hours(_ money: Money, on day: FinancialDate) -> Double? {
        basis?.hours(ExactRational(money.amount), in: money.currency, on: day).flatMap(OverviewChartGeometry.number)
    }
}
