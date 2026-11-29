#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    extension EnvironmentValues {
        @Entry var lumenReserveStill = false
    }

    struct LumenReserveMark: View {
        let reserve: LumenReserve
        let mood: LumenHeroMood
        var cut: Int?
        var afterSave = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            LumenReserveLayers(
                reserve: reserve, total: reserve.total, limit: reserve.limit, mood: mood.lumen, cut: cut,
                afterSave: afterSave
            )
            .animation(reduceMotion ? nil : Motion.settle(LumenHeroMotion.fill), value: reserve)
            .accessibilityHidden(true)
        }
    }

    private struct LumenReserveLayers: View, Animatable {
        let reserve: LumenReserve
        var total: Double
        var limit: Double
        let mood: LumenMood
        let cut: Int?
        let afterSave: Bool
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.lumenReserveStill) private var still
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        var animatableData: AnimatablePair<Double, Double> {
            get { .init(total, limit) }
            set { (total, limit) = (newValue.first, newValue.second) }
        }

        private var look: LumenReserveLook {
            LumenReserveLook(
                reserve: reserve.settling(total: total, limit: limit), mood: mood,
                paint: LumenThreadPaint(
                    tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased,
                    line: min(line, LumenReserveLook.weightLimit)),
                neutral: OverviewColors(palette: palette).neutral, negative: Lumen.overspend, hidden: hidden)
        }

        var body: some View {
            let look = look
            ZStack(alignment: .topLeading) {
                if look.paint.dark, !look.paint.plain {
                    Canvas { context, size in look.scene(width: size.width).drawGlow(in: &context) }
                }
                Canvas { context, size in look.scene(width: size.width).drawTracks(in: &context) }
                Canvas { context, size in look.scene(width: size.width).drawLit(in: &context) }
                    .lumenHeroBand(across: look.reserve.fraction)
                LumenReserveOverLayer(look: look, afterSave: afterSave)
                if look.runs {
                    LumenHeroClock(speed: LumenHeroThreads.speed(pace: look.reserve.pace), enabled: !still) { time in
                        if let time {
                            Canvas(rendersAsynchronously: true) { @Sendable [look] context, size in
                                look.scene(width: size.width).drawRuns(time: time, in: &context)
                            }
                        }
                    }
                }
            }
            .frame(height: look.height)
            .mask { LumenReserveCut(cut: cut, days: look.reserve.days, plain: look.paint.plain) }
            .overlay { LumenReserveDot(look: look, cut: cut) }
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }
    }

    private struct LumenReserveOverLayer: View {
        let look: LumenReserveLook
        let afterSave: Bool

        var body: some View {
            GeometryReader { proxy in
                let scene = look.scene(width: proxy.size.width)
                let zone = scene.zone
                Canvas { context, _ in
                    context.translateBy(x: -zone.minX, y: -zone.minY)
                    scene.drawOver(in: &context)
                }
                .frame(width: zone.width, height: zone.height)
                .inkBleedOnFlip(status: look.starts.isEmpty ? .within : .over, size: zone.size, afterSave: afterSave)
                .offset(x: zone.minX, y: zone.minY)
            }
            .allowsHitTesting(false)
        }
    }

    private struct LumenReserveCut: View {
        let cut: Int?
        let days: Int
        let plain: Bool

        var body: some View {
            if let cut {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Color.black.opacity(plain ? 0.45 : 0.3)
                        Color.black.frame(width: proxy.size.width * CGFloat(cut + 1) / CGFloat(max(days, 1)))
                    }
                }
            } else {
                Color.black
            }
        }
    }

    private struct LumenReserveDot: View {
        let look: LumenReserveLook
        let cut: Int?

        var body: some View {
            GeometryReader { proxy in
                if let cut, let point = look.scene(width: proxy.size.width).point(day: cut) {
                    let side = NativeChartStyle.markDiameter + (look.paint.plain ? 1 : 0)
                    Circle().fill(look.paint.ink).frame(width: side, height: side).position(point)
                }
            }
            .allowsHitTesting(false)
        }
    }
#endif
