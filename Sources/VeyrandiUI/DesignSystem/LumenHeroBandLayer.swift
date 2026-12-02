#if os(iOS)
    import SwiftUI

    @MainActor
    struct LumenHeroTilt: DynamicProperty {
        @Environment(\.lumenOpticsResponses) private var responses

        var hasSource: Bool { responses != nil }

        func value(at date: Date) -> Double? {
            guard let lean = responses?.moment(at: date).tilt else { return nil }
            let tilt = min(max(lean.x / LumenOpticsResponses.limit, -1), 1)
            return LumenHeroBand.presence(tilt: tilt) < LumenHeroBand.least ? nil : tilt
        }
    }

    private struct LumenHeroBandShape: View {
        let stops: [Gradient.Stop]
        let center: Double
        let across: Double

        static let light = stops(peak: LumenHeroBand.limit)
        static let dark = stops(peak: 1)

        private static func stops(peak: Double) -> [Gradient.Stop] {
            LumenHeroBand.profile(peak: peak).map { .init(color: .white.opacity($0.cover), location: $0.place) }
        }

        var body: some View {
            GeometryReader { proxy in
                let bundle = proxy.size.width * across
                LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
                    .frame(width: bundle * LumenHeroBand.width * LumenHeroBand.spread * 2)
                    .position(x: bundle * center, y: proxy.size.height / 2)
            }
            .environment(\.layoutDirection, .leftToRight)
            .allowsHitTesting(false)
        }
    }

    private struct LumenHeroBandLayer: ViewModifier {
        let across: Double
        private var gate = LumenLoopGate()
        private var tilt = LumenHeroTilt()
        @State private var live = false
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction

        static var frame: Double { 1.0 / 60.0 }
        static var idle: Double { 0.5 }

        init(across: Double) {
            self.across = across
        }

        func body(content: Content) -> some View {
            if tilt.hasSource, gate.moves, contrast != .increased {
                let interval = live ? Self.frame : Self.idle
                gate.watch(
                    TimelineView(.animation(minimumInterval: interval, paused: !gate.runs)) { timeline in
                        let lean = tilt.value(at: timeline.date)
                        layer(content, lean: lean).onChange(of: lean != nil, initial: true) { _, now in live = now }
                    })
            } else {
                content
            }
        }

        @ViewBuilder private func layer(_ content: Content, lean: Double?) -> some View {
            if let lean {
                let center = LumenHeroBand.center(tilt: direction == .rightToLeft ? -lean : lean)
                content.overlay { band(content, center: center, presence: LumenHeroBand.presence(tilt: lean)) }
                    .compositingGroup()
            } else {
                content
            }
        }

        @ViewBuilder private func band(_ content: Content, center: Double, presence: Double) -> some View {
            if colorScheme == .dark {
                content.opacity(LumenHeroBand.limit * presence)
                    .mask { LumenHeroBandShape(stops: LumenHeroBandShape.dark, center: center, across: across) }
                    .blendMode(.plusLighter)
            } else {
                LumenHeroBandShape(stops: LumenHeroBandShape.light, center: center, across: across)
                    .opacity(presence)
                    .blendMode(.destinationOut)
            }
        }
    }

    extension View {
        func lumenHeroBand(across: Double = 1) -> some View {
            modifier(LumenHeroBandLayer(across: across))
        }
    }
#endif
