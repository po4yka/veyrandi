#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct LumenLabReserveLightMark: View {
        let plan: LumenLabReservePlan
        let variant: LumenLabReserveVariant
        var flow = true
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line: CGFloat = 1.4

        private var look: LumenLabReserveLook {
            let colors = OverviewColors(palette: palette)
            let tint = Lumen.tint(palette)
            let kinds: [CategoryColor] = [.housing, .groceries, .eating, .transport]
            return LumenLabReserveLook(
                plan: plan, variant: variant, flow: flow, ends: plan.reserve.ends(flow: flow),
                starts: plan.reserve.starts(flow: flow), ink: colors.ink, neutral: colors.neutral, tint: tint,
                negative: Lumen.overspend, arc: plan.mood.lumen.arc(tint: tint),
                kinds: kinds.map { OverviewColors.category($0) }, dark: colorScheme == .dark,
                plain: contrast == .increased, line: min(line, 2.6))
        }

        var body: some View {
            let look = look
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    look.scene(width: size.width).drawStill(in: &context)
                }
                LumenLabReserveBandLayer(look: look)
                LumenLabReserveOverLayer(look: look)
                if look.runs {
                    LumenLabClock { time in
                        Canvas(rendersAsynchronously: true) { @Sendable [look] context, size in
                            look.scene(width: size.width, time: time).drawRuns(in: &context)
                        }
                    }
                }
            }
            .frame(height: look.height)
            .animation(reduceMotion ? nil : Motion.settle(), value: look.height)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
        }
    }

    private struct LumenLabReserveLitMask: View, Equatable {
        let look: LumenLabReserveLook

        var body: some View {
            Canvas { context, size in
                look.scene(width: size.width).drawLit(in: &context)
            }
        }
    }

    private struct LumenLabReserveBandLayer: View {
        let look: LumenLabReserveLook
        @Environment(\.lumenLabTilt) private var tilt
        @Environment(\.lumenLabBandWidth) private var bandWidth
        @Environment(\.lumenLabReserveBand) private var limit
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            if let tilt, !reduceMotion, !look.plain, look.lit > 0, look.plan.cut == nil {
                let color = look.dark ? Color.white : Lumen.page
                let stops = (0...24).map { step -> Gradient.Stop in
                    let place = Double(step) / 24
                    let cover = LumenLabReserveBand.cover(at: place, tilt: tilt, width: bandWidth, limit: limit)
                    return .init(color: color.opacity(cover), location: place)
                }
                LinearGradient(stops: stops, startPoint: .leading, endPoint: UnitPoint(x: look.fraction, y: 0.5))
                    .mask { LumenLabReserveLitMask(look: look).equatable() }
                    .allowsHitTesting(false)
            }
        }
    }

    private struct LumenLabReserveOverLayer: View {
        let look: LumenLabReserveLook

        var body: some View {
            GeometryReader { proxy in
                let scene = look.scene(width: proxy.size.width)
                let zone = scene.zone
                Canvas { context, _ in
                    context.translateBy(x: -zone.minX, y: -zone.minY)
                    scene.drawOver(in: &context)
                }
                .frame(width: zone.width, height: zone.height)
                .inkBleedOnFlip(status: look.over ? .over : .within, size: zone.size, afterSave: true)
                .offset(x: zone.minX, y: zone.minY)
            }
            .allowsHitTesting(false)
        }
    }
#endif
