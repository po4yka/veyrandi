import Foundation
import SwiftUI
import VeyrandiApplication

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
