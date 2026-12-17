#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenAgendaFold {
        static let weekHeight: CGFloat = 112
        static let compactHeight: CGFloat = 88
        static let weekTravel = weekHeight - compactHeight

        let offset: CGFloat
        let height: CGFloat
        let returning: CGFloat

        var closed: CGFloat { min(1, max(0, offset / height)) }
        var compact: CGFloat {
            let progress = min(1, max(0, (offset - height) / Self.weekTravel))
            return progress * (1.5 - 0.5 * progress)
        }

        var blur: CGFloat { closed * 10 }
        var opacity: Double { max(0, 1 - closed * 1.65) }
        var scale: CGFloat { 1 - 0.28 * closed }
    }

    private struct LumenAgendaOpening: Shape {
        let fold: LumenAgendaFold
        let top: CGFloat

        func path(in rect: CGRect) -> Path {
            let distance = fold.closed * 112
            guard distance < 110 else { return Path() }
            let split = 68 - fold.returning * 14
            let gap = (fold.height - fold.offset) / 2
            let corner = Lumen.cardRadius
            let waist = gap * sqrt(unit((93 - distance) / 6))
            let edge = waist + corner
            var path = Path()
            path.move(to: CGPoint(x: 0, y: -edge))
            if distance < split {
                let onset = 25 * (1 - fold.returning)
                let pinch = unit((distance - onset) / (split - onset))
                let center = gap * sqrt(1 - pinch * pinch)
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
                let progress = (distance - split) / (93 - split)
                let fraction = acos(2 * unit(progress) - 1) / .pi
                let width = (rect.midX - corner) * pow(fraction, 1 + fold.returning * 0.18)
                let part = wing(corner: corner, waist: waist, width: width, distance: distance)
                path.addPath(part)
                path.addPath(part, transform: CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: rect.width, ty: 0))
            }
            path.closeSubpath()
            return path.offsetBy(dx: 0, dy: top + gap)
        }

        private func wing(corner: CGFloat, waist: CGFloat, width: CGFloat, distance: CGFloat) -> Path {
            let edge = waist + corner
            var path = Path()
            path.move(to: CGPoint(x: 0, y: -edge))
            if distance >= 93 {
                let fraction = (110 - distance) / 17
                let reach = (30 * (1 - sqrt(1 - fraction * fraction)) + 5 * fraction) * 4 / 3
                path.addCurve(
                    to: CGPoint(x: 0, y: edge), control1: CGPoint(x: reach, y: -edge * 0.16),
                    control2: CGPoint(x: reach, y: edge * 0.16))
            } else {
                let tip = corner + width
                let control = corner + width * 0.62
                path.addCurve(
                    to: CGPoint(x: corner, y: -waist), control1: CGPoint(x: 0, y: -waist - corner * 0.3),
                    control2: CGPoint(x: corner * 0.3, y: -waist))
                path.addCurve(
                    to: CGPoint(x: tip, y: 0), control1: CGPoint(x: control, y: -waist),
                    control2: CGPoint(x: tip, y: -waist * 0.54))
                path.addCurve(
                    to: CGPoint(x: corner, y: waist), control1: CGPoint(x: tip, y: waist * 0.54),
                    control2: CGPoint(x: control, y: waist))
                path.addCurve(
                    to: CGPoint(x: 0, y: edge), control1: CGPoint(x: corner * 0.3, y: waist),
                    control2: CGPoint(x: 0, y: waist + corner * 0.3))
            }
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
            LumenVeilFill()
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
