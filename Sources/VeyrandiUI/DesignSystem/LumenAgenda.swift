#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenAgendaFold {
        static let weekHeight: CGFloat = 112
        static let compactHeight: CGFloat = 88
        private static let referenceTravel: CGFloat = 206
        private static let referenceLead: CGFloat = 112

        let offset: CGFloat
        let height: CGFloat
        let returning: CGFloat

        var travel: CGFloat { height + Self.weekHeight - Self.compactHeight }
        var distance: CGFloat { min(1, max(0, offset / travel)) * Self.referenceTravel }
        var closed: CGFloat { min(1, distance / Self.referenceLead) }
        var gap: CGFloat { height * (1 - closed) - min(0, offset) }

        var compact: CGFloat {
            let progress = max(0, distance - Self.referenceLead) / (Self.referenceTravel - Self.referenceLead)
            return progress * (1.5 - 0.5 * progress)
        }

        var split: CGFloat { 68 - returning * 14 }

        var sideFraction: CGFloat {
            guard distance > split else { return 1 }
            guard distance < 110 else { return 0 }
            if distance >= 93 {
                let remaining = (110 - distance) / 17
                return 0.15 * (1 - sqrt(1 - remaining * remaining)) + 0.025 * remaining
            }
            let progress = (distance - split) / (93 - split)
            let arc = acos(2 * progress - 1) / .pi
            let bend = 0.55 - arc + returning * (0.19 - 0.47 * arc)
            return 0.175 + 0.825 * arc + arc * (1 - arc) * bend
        }

        var blur: CGFloat { closed * 10 }
        var opacity: Double { max(0, 1 - closed * 1.65) }
        var scale: CGFloat { 1 - 0.28 * closed }
    }

    private struct LumenAgendaOpening: Shape {
        let fold: LumenAgendaFold
        let top: CGFloat

        func path(in rect: CGRect) -> Path {
            let distance = fold.distance
            guard distance < 110 else { return Path() }
            let split = fold.split
            let waist = fold.gap / 2
            let corner = Lumen.cardRadius
            let edge = waist + corner
            var path = Path()
            path.move(to: CGPoint(x: 0, y: -edge))
            if distance < split {
                let onset = 25 * (1 - fold.returning)
                let pinch = unit((distance - onset) / (split - onset))
                let center = waist * sqrt(1 - pinch * pinch)
                let inset = (rect.midX - corner) * 0.48
                for side: CGFloat in [1, -1] {
                    func point(_ across: CGFloat, _ rise: CGFloat) -> CGPoint {
                        CGPoint(x: rect.midX + side * (across - rect.midX), y: -side * rise)
                    }
                    path.addLine(to: point(0, edge))
                    path.addCurve(
                        to: point(corner, waist), control1: point(0, waist + corner * 0.3),
                        control2: point(corner * 0.3, waist))
                    path.addCurve(
                        to: point(rect.midX, center), control1: point(corner + inset, waist),
                        control2: point(rect.midX - inset, center))
                    path.addCurve(
                        to: point(rect.width - corner, waist), control1: point(rect.midX + inset, center),
                        control2: point(rect.width - corner - inset, waist))
                    path.addCurve(
                        to: point(rect.width, edge), control1: point(rect.width - corner * 0.3, waist),
                        control2: point(rect.width, waist + corner * 0.3))
                }
            } else {
                let tip = rect.midX * fold.sideFraction
                guard tip > 0 else { return Path() }
                let part = wing(edge: edge, gap: waist, tip: tip)
                path.addPath(part)
                path.addPath(part, transform: CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: rect.width, ty: 0))
            }
            path.closeSubpath()
            return path.offsetBy(dx: 0, dy: top + waist)
        }

        private func wing(edge: CGFloat, gap: CGFloat, tip: CGFloat) -> Path {
            let shoulder = min(Lumen.cardRadius, tip / 2)
            let waist = gap + (edge * 0.44 - gap) * unit((fold.distance - 93) / 7)
            let reach = (tip - shoulder) * 0.62
            let rise = waist * 0.54 * unit((fold.distance - 87) / 6)
            let innerRise = rise * (shoulder * 0.7 / reach)
            let outerRise = waist + (edge - waist) * 0.3
            var path = Path()
            path.move(to: CGPoint(x: 0, y: -edge))
            path.addCurve(
                to: CGPoint(x: shoulder, y: -waist), control1: CGPoint(x: 0, y: -outerRise),
                control2: CGPoint(x: shoulder * 0.3, y: -waist - innerRise))
            path.addCurve(
                to: CGPoint(x: tip, y: 0), control1: CGPoint(x: shoulder + reach, y: -waist + rise),
                control2: CGPoint(x: tip, y: -(waist - rise) * 0.54))
            path.addCurve(
                to: CGPoint(x: shoulder, y: waist), control1: CGPoint(x: tip, y: (waist - rise) * 0.54),
                control2: CGPoint(x: shoulder + reach, y: waist - rise))
            path.addCurve(
                to: CGPoint(x: 0, y: edge), control1: CGPoint(x: shoulder * 0.3, y: waist + innerRise),
                control2: CGPoint(x: 0, y: outerRise))
            path.closeSubpath()
            return path
        }

        private func unit(_ value: CGFloat) -> CGFloat { min(1, max(0, value)) }
    }

    struct LumenAgendaSurface: View {
        let fold: LumenAgendaFold
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.colorScheme) private var scheme

        var body: some View {
            let opening = LumenAgendaOpening(fold: fold, top: LumenAgendaFold.weekHeight)
            let increased = contrast == .increased
            let ink = increased ? 0.3 : (scheme == .light ? 0.10 : 0.20)
            RoundedRectangle(cornerRadius: Lumen.cardRadius, style: .continuous).fill(Lumen.card)
                .overlay { LumenVeilEdge() }
                .overlay { opening.stroke(Color.primary.opacity(ink), lineWidth: increased ? 3 : 2) }
                .overlay { opening.blendMode(.destinationOut) }
                .compositingGroup()
                .clipped()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    struct LumenAgendaBand<Content: View>: View {
        let fold: LumenAgendaFold
        @ViewBuilder let content: () -> Content

        var body: some View {
            content()
                .scaleEffect(fold.scale)
                .blur(radius: fold.blur)
                .opacity(fold.opacity)
                .mask { LumenAgendaOpening(fold: fold, top: 0) }
                .allowsHitTesting(false)
                .accessibilityHidden(fold.closed > 0.4)
        }
    }
#endif
