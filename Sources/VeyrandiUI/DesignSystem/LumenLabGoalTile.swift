#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum LumenLabGoalPlace: String, CaseIterable, Identifiable, Sendable {
        case page
        case strip
        case wedge
        case cone
        case ring

        var id: String { rawValue }

        var title: String {
            switch self {
            case .page: "Page"
            case .strip: "Strip"
            case .wedge: "Wedge"
            case .cone: "Cone"
            case .ring: "Ring"
            }
        }

        var shape: LumenLabGoalShape? {
            switch self {
            case .strip: LumenLabGoalShape(count: 10, bleed: 10, target: 4, over: 4, bulge: 7, gap: 8)
            case .wedge: LumenLabGoalShape(count: 10, bleed: 10, target: 4, over: 4, bulge: 7, lens: 0, gap: 8)
            case .cone: LumenLabGoalShape(count: 9, pitch: 4, bleed: 10, target: 4, over: 4, bulge: 8, lens: 0, gap: 6)
            case .page, .ring: nil
            }
        }
    }

    struct LumenLabGoalTileSample: Identifiable, Sendable {
        let id: String
        let title: String
        let fraction: Double
        let percent: String
        let funded: String
        let target: String
        let left: String?

        static let side: CGFloat = 72
        static let line: CGFloat = 10

        static let all = [
            LumenLabGoalTileSample(
                id: "low", title: "New bike", fraction: 0.08, percent: "8 %", funded: "96", target: "1200",
                left: "1104"),
            LumenLabGoalTileSample(
                id: "middle", title: "Reserve", fraction: 0.55, percent: "55 %", funded: "3300", target: "6000",
                left: "2700"),
            LumenLabGoalTileSample(
                id: "full", title: "Vacation", fraction: 1, percent: "100 %", funded: "2000", target: "2000",
                left: nil),
            LumenLabGoalTileSample(
                id: "over", title: "Laptop", fraction: 1.12, percent: "112 %", funded: "1680", target: "1500",
                left: nil),
        ]

        static func money(_ text: String?) -> Money? {
            guard let text, let currency = Currency(supportedCode: "EUR") else { return nil }
            return Money.ifValid(text, currency: currency)
        }
    }

    struct LumenLabGoalTile: View {
        let place: LumenLabGoalPlace
        let mood: LumenMood
        let sample: LumenLabGoalTileSample
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.layoutDirection) private var direction

        private var paint: LumenLabGoalPaint {
            let plain = contrast == .increased
            return LumenLabGoalPaint(
                colors: mood.arc(tint: Lumen.tint(palette)), ink: OverviewColors(palette: palette).ink,
                dark: colorScheme == .dark, plain: plain, hidden: hidden, glass: !plain && !reduceTransparency)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    LumenBadge(symbol: "flag", hue: Lumen.tint(palette))
                    Text(verbatim: sample.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                        .foregroundStyle(OverviewColors.secondaryLabel)
                }
                .frame(minHeight: 44)
                VStack(alignment: .leading, spacing: 8) {
                    LumenMoneyText(money: LumenLabGoalTileSample.money(sample.funded), size: .card)
                    Text(verbatim: "of " + (hidden ? "••••" : target))
                        .font(.body).monospacedDigit().foregroundStyle(OverviewColors.secondaryLabel)
                    Spacer(minLength: 4)
                    chart
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .lumenCard(padding: 16, hue: Lumen.tint(palette))
        }

        private var target: String {
            LumenLabGoalTileSample.money(sample.target).map { Localizer(locale: locale).money($0) } ?? ""
        }

        @ViewBuilder private var chart: some View {
            if place == .ring || place == .cone {
                let figure = self.figure.frame(width: LumenLabGoalTileSample.side, height: LumenLabGoalTileSample.side)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        figure
                        if !hidden { caption.fixedSize() }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        figure
                        if !hidden { caption }
                    }
                }
            } else if let shape = place.shape {
                VStack(alignment: .leading, spacing: 8) {
                    mark(shape)
                    if !hidden {
                        HStack(alignment: .lastTextBaseline, spacing: 8) {
                            caption
                            Spacer(minLength: 0)
                            percent
                        }
                    }
                }
            }
        }

        @ViewBuilder private var figure: some View {
            if let shape = place.shape {
                VStack(spacing: 6) {
                    mark(shape)
                    if !hidden { percent }
                }
            } else {
                let side = Double(LumenLabGoalTileSample.side - LumenLabGoalTileSample.line)
                let trim = OverviewChartGeometry.progressRingTrim(
                    fraction: sample.fraction, diameter: side, lineWidth: Double(LumenLabGoalTileSample.line))
                ZStack {
                    LumenTileRing(trim: hidden ? nil : trim)
                    if !hidden { percent }
                }
            }
        }

        private var percent: some View {
            Text(verbatim: sample.percent).font(.subheadline.weight(.semibold)).monospacedDigit()
        }

        @ViewBuilder private var caption: some View {
            if let left = sample.left {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "To go").font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    OverviewAmount(money: LumenLabGoalTileSample.money(left))
                }
            } else {
                Label {
                    Text(verbatim: "Reached")
                } icon: {
                    Image(systemName: "checkmark").foregroundStyle(Lumen.income)
                }
                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }

        private func mark(_ shape: LumenLabGoalShape) -> some View {
            let paint = self.paint
            let fraction = sample.fraction
            return Canvas { context, size in
                let strip = LumenLabGoalStrip(size: size, shape: shape)
                let share = LumenLabGoalMath.rest(fraction: fraction, length: Double(strip.length), gap: shape.gap)
                strip.draw(share: share, reached: fraction >= 1, paint: paint, in: &context)
            }
            .padding(-shape.bleed)
            .frame(height: shape.tall)
            .frame(maxWidth: .infinity)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }
    }

    struct LumenLabGoalTiles: View {
        let place: LumenLabGoalPlace
        let mood: LumenMood
        let hidden: Bool

        var body: some View {
            let samples = LumenLabGoalTileSample.all
            Grid(horizontalSpacing: Lumen.cardGap, verticalSpacing: Lumen.cardGap) {
                ForEach([0, 2], id: \.self) { first in
                    GridRow {
                        LumenLabGoalTile(place: place, mood: mood, sample: samples[first])
                        LumenLabGoalTile(place: place, mood: mood, sample: samples[first + 1])
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .environment(\.amountsHidden, hidden)
            .accessibilityIdentifier("lumenLab.goal.tiles")
        }
    }
#endif
