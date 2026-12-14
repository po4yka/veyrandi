#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenTripTrack: View {
        let fraction: Double
        var today: Double?
        var over = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast
        @State private var appeared = false
        private let height: CGFloat = 10
        private let tickOverhang: CGFloat = 5

        var body: some View {
            let shown = min(1, max(0, fraction))
            let ink = over ? Lumen.overspend : Color.primary
            GeometryReader { geometry in
                let width = geometry.size.width
                let fill = width * (reduceMotion || appeared ? shown : 0)
                let tick = today.map { min(width - 7, max(0, width * $0 - 3.5)) }
                ZStack(alignment: .leading) {
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(contrast == .increased ? 0.3 : 0.12))
                            .frame(height: height)
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [ink.opacity(contrast == .increased ? 1 : 0.55), ink],
                                    startPoint: .leading, endPoint: .trailing)
                            )
                            .frame(width: max(height, fill), height: height)
                            .opacity(fill > 0 && (appeared || !reduceMotion) ? 1 : 0)
                            .id(reduceMotion ? shown : 0)
                            .transition(.opacity)
                        if let tick {
                            Capsule().frame(width: 7, height: height + 2 * tickOverhang)
                                .offset(x: tick)
                                .blendMode(.destinationOut)
                                .id(reduceMotion ? today : nil)
                                .transition(.opacity)
                        }
                    }
                    .compositingGroup()
                    if let tick {
                        Capsule().fill(Color.primary)
                            .frame(width: 3, height: height + 2 * tickOverhang)
                            .offset(x: tick + 2)
                            .id(reduceMotion ? today : nil)
                            .transition(.opacity)
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: height + 2 * tickOverhang)
            .animation(reduceMotion ? Motion.fade : Motion.settle(Motion.long), value: appeared)
            .animation(reduceMotion ? Motion.fade : Motion.settle(), value: fraction)
            .animation(reduceMotion ? Motion.fade : Motion.settle(), value: today)
            .onAppear { appeared = true }
            .accessibilityHidden(true)
        }
    }
#endif
