#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication

    struct LumenOpticsRecipe {
        var variant: LumenOpticsVariant
        var mood: LumenMood
        var lines: Bool
        var day: LumenOpticsDay
        var dark: Bool
        var tuning: [String: Double]
        var hasRange = true
        var palette: NativePalette
        var environment: EnvironmentValues

        private static let paperShade = 0.045
        private static let paperVeil = 0.85
        private static let paperLift = 0.4
        private static let paperMost: Float = 0.9
        static let brightLift = 0.35
        static let brightStops = 1.2
        private static let darkNeutral = 0.6
        private static let white = Color.Resolved(red: 1, green: 1, blue: 1)
        private static let black = Color.Resolved(red: 0, green: 0, blue: 0)

        func light(inset: SIMD2<Double>, scale: Double, still: Bool, paused: Bool) -> LumenOpticsLight? {
            guard let look = LumenOpticsLook.look(variant, dark: dark, tuning: tuning) else { return nil }
            let paper = !dark && day.hasPaper
            var page = Lumen.page.resolve(in: environment)
            if paper { page = Self.mixed(page, with: Self.black, by: Self.paperShade) }
            let card = Lumen.card.resolve(in: environment)
            let veil = paper ? Self.paperVeil : Double(Lumen.veil.resolve(in: environment).opacity)
            var stops = stops(page: page, card: card, veil: veil, lift: paper ? Self.paperLift : 0)
            var bright: Color?
            var brightIsLight = true
            let pure = self.stops(page: page, card: card, veil: veil, lift: 0).first
            if !dark, day.isBright, hasRange, let pure {
                var plain = Self.mixed(pure, with: Self.white, by: tuning["lift"] ?? Self.brightLift)
                plain.opacity = 1
                let exposure = tuning["stops"] ?? Self.brightStops
                bright = Color(plain).exposureAdjust(exposure)
                brightIsLight =
                    LumenOpticsContrast.luminance(Self.plain(plain), gain: pow(2, exposure))
                    >= LumenOpticsContrast.luminance(Self.plain(page))
            }
            if paper {
                stops = stops.map { stop in
                    var capped = stop
                    capped.opacity = min(stop.opacity, Self.paperMost)
                    return capped
                }
            }
            let limit = LumenOpticsLight.textLimit(stops: stops, page: page, card: card, veil: veil, inks: inks)
            var light = LumenOpticsLight(
                look: look, stops: stops, page: page, card: card, inset: inset, veil: veil, textLimit: limit,
                scale: scale, still: still, paused: paused)
            if paper { light.edgeShare = 1 }
            light.bright = bright
            light.brightIsLight = brightIsLight
            return light
        }

        private static func plain(_ color: Color.Resolved) -> SIMD3<Double> {
            SIMD3(Double(color.red), Double(color.green), Double(color.blue))
        }

        private var inks: [Color.Resolved] {
            [Lumen.secondaryInk, Lumen.income, Lumen.warning, Lumen.overspend, Lumen.tint(palette)]
                .map { $0.resolve(in: environment) }
        }

        private func stops(page: Color.Resolved, card: Color.Resolved, veil: Double, lift: Double) -> [Color.Resolved] {
            var colors: [Color.Resolved]
            if lines, let hex = LumenOpticsPalette.lines(mood, dark: dark) {
                colors = hex.map { LumenOpticsPalette.resolved($0, opacity: 1) }
            } else {
                colors = mood.stops.map { $0.resolve(in: environment) }
                if dark, mood == .deficit {
                    colors = [Self.mixed(colors[1], with: colors[2], by: 0.5), colors[2], colors[0]]
                }
            }
            if lift > 0 { colors = colors.map { Self.mixed($0, with: Self.white, by: lift) } }
            let part = dark ? (mood == .neutral ? Self.darkNeutral : LumenBackdrop.dark) : 1
            return colors.map { color in
                var stop = color
                let limit = LumenOpticsLight.pageLimit(color, page: page, card: card, veil: veil, inks: inks)
                stop.opacity = Float(limit * part)
                return stop
            }
        }

        private static func mixed(
            _ color: Color.Resolved, with other: Color.Resolved, by part: Double
        ) -> Color.Resolved {
            let share = Float(part)
            return Color.Resolved(
                red: color.red * (1 - share) + other.red * share,
                green: color.green * (1 - share) + other.green * share,
                blue: color.blue * (1 - share) + other.blue * share, opacity: color.opacity)
        }
    }
#endif
