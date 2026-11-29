#if os(iOS)
    import SwiftUI

    @MainActor
    struct LumenHeroTilt: DynamicProperty {
        #if DEBUG
            @Environment(\.lumenOpticsResponses) private var responses
        #endif

        var hasSource: Bool {
            #if DEBUG
                return responses != nil
            #else
                return false
            #endif
        }

        func value(at date: Date) -> Double? {
            #if DEBUG
                guard let lean = responses?.moment(at: date).tilt, lean != .zero else { return nil }
                return min(max(lean.x / LumenOpticsResponses.limit, -1), 1)
            #else
                return nil
            #endif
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
        private var loop = LumenHeroLoop()
        private var tilt = LumenHeroTilt()
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction

        static var frame: Double { 1.0 / 60.0 }

        init(across: Double) {
            self.across = across
        }

        func body(content: Content) -> some View {
            if tilt.hasSource, loop.moves, contrast != .increased {
                loop.watch(
                    content
                        .overlay {
                            TimelineView(.animation(minimumInterval: Self.frame, paused: !loop.runs)) { timeline in
                                if let lean = tilt.value(at: timeline.date) {
                                    band(content, lean: direction == .rightToLeft ? -lean : lean)
                                }
                            }
                        }
                        .compositingGroup())
            } else {
                content
            }
        }

        @ViewBuilder private func band(_ content: Content, lean: Double) -> some View {
            let center = LumenHeroBand.center(tilt: lean)
            if colorScheme == .dark {
                content.opacity(LumenHeroBand.limit)
                    .mask { LumenHeroBandShape(stops: LumenHeroBandShape.dark, center: center, across: across) }
                    .blendMode(.plusLighter)
            } else {
                LumenHeroBandShape(stops: LumenHeroBandShape.light, center: center, across: across)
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
