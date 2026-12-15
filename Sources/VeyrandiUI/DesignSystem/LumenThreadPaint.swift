#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    extension LumenHeroMood {
        var lumen: LumenMood {
            switch self {
            case .surplus: .surplus
            case .neutral: .neutral
            case .deficit: .deficit
            }
        }
    }

    extension LumenRootBackdrop {
        init(mood: LumenMood, hero: LumenHeroMood?, optics: Bool = false) {
            self.init(mood: hero?.lumen ?? mood, optics: optics)
        }
    }

    struct LumenThreadRun {
        let head: CGFloat
        let track: ClosedRange<CGFloat>
        let first: CGFloat
        let last: CGFloat
        var fade: CGFloat = 1
    }

    extension LumenThreadPaint {
        func arc(_ mood: LumenMood) -> [Color] {
            mood.arc(tint: tint)
        }

        func bright(_ arc: [Color]) -> Color {
            dark ? .white : arc[1]
        }

        func head(at point: CGPoint, color: Color, in context: inout GraphicsContext) {
            let side = headSide
            let dot = Path(ellipseIn: CGRect(x: point.x - side / 2, y: point.y - side / 2, width: side, height: side))
            if dark, !plain {
                var glow = context
                glow.addFilter(.shadow(color: color.opacity(0.7), radius: side))
                glow.fill(dot, with: .color(color))
            } else {
                context.fill(dot, with: .color(color))
            }
        }

        func run(
            _ run: LumenThreadRun, color: @autoclosure () -> Color, in context: inout GraphicsContext,
            part: (CGFloat, CGFloat) -> Path
        ) {
            let length = run.track.upperBound - run.track.lowerBound
            let tail = run.track.lowerBound + (run.head - 0.22) * length
            let front = run.track.lowerBound + run.head * length
            let (start, end) = (max(run.first, tail), min(run.last, front))
            var strength = run.fade * LumenHeroThreads.ease(run.head / 0.14)
            guard strength > 0.02, end - start > 3 else { return }
            let shade = dark ? Color.white : color()
            strength *= dark ? 0.6 : 0.8
            let light = Gradient(stops: [
                .init(color: shade.opacity(0), location: 0), .init(color: shade.opacity(strength), location: 0.8),
                .init(color: shade.opacity(0), location: 1),
            ])
            context.stroke(
                part(start, end),
                with: .linearGradient(light, startPoint: CGPoint(x: tail, y: 0), endPoint: CGPoint(x: front, y: 0)),
                style: StrokeStyle(lineWidth: runWeight, lineCap: .butt, lineJoin: .round))
        }
    }
#endif
