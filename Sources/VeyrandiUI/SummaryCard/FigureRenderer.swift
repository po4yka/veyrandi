import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct FigureRenderer {
    let selected: Bool
    let lifeTime: NativeLifeTime?
    let hidden: Bool
    let locale: Locale

    var available: NativeLifeTime? { hidden ? nil : lifeTime }
    var basis: NativeLifeTime? { selected ? available : nil }

    func time(_ figure: NativeFigure) -> NativeLifeTimeValue? {
        basis.flatMap { figure.time(in: $0) }
    }

    func times(_ figures: [NativeFigure]) -> [NativeLifeTimeValue]? {
        basis.flatMap { NativeFigure.block(figures, in: $0) }
    }

    func text(_ figure: NativeFigure) -> (shown: String, spoken: String)? {
        time(figure).map { Localizer(locale: locale).figure($0, as: figure.meaning) }
    }

    func texts(_ figures: [NativeFigure]) -> [(shown: String, spoken: String)]? {
        times(figures).map { zip($0, figures).map { Localizer(locale: locale).figure($0, as: $1.meaning) } }
    }

    func spent(_ parts: [NativeLifeTimePart]) -> ExactRational? {
        basis.flatMap { $0.flow(parts).expense }
    }

    func limit(_ money: Money, on day: FinancialDate?, spent parts: [NativeLifeTimePart]?) -> (
        limit: ExactRational, spent: ExactRational
    )? {
        guard let basis, let day, let parts, let limit = basis.value(of: money, on: day)?.hours,
            let spent = spent(parts)
        else { return nil }
        return (limit, spent)
    }

    func text(_ money: Money, on day: FinancialDate?, as meaning: NativeFigure.Meaning) -> (
        shown: String, spoken: String
    )? {
        day.flatMap { text(NativeFigure(.dated(money, $0), as: meaning)) }
    }

    func spending(_ reports: NativeLifeTimeReportParts..., estimated: Bool) -> (shown: String, spoken: String)? {
        guard let basis else { return nil }
        let hours = reports.reduce(ExactRational?.some(.zero)) { NativeLifeTime.sum($0, basis.expense($1)?.expense) }
        guard let time = hours.flatMap({ text(NativeFigure(.hours($0), as: .level)) }) else { return nil }
        guard estimated else { return time }
        return ("\u{2248}\u{00A0}" + time.shown, Localizer(locale: locale)("About \(time.spoken)"))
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
