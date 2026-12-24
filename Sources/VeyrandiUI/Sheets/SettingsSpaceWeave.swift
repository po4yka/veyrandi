#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct SettingsSpaceWeave: Equatable, Sendable {
        let petals: Int
        let threads: Int

        private static let depth = 0.24
        private static let ring = 0.9
        private static let edge = 0.97

        init(spaceID: SpaceID) {
            let seed = withUnsafeBytes(of: spaceID.rawValue.uuid) { bytes in
                bytes.reduce(UInt64(14_695_981_039_346_656_037)) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 }
            }
            petals = 5 + Int((seed >> 8) % 5)
            threads = 3 + Int((seed >> 24) % 3)
        }

        func radius(angle: Double, thread: Int, bloom: Double) -> Double {
            let shift = 2 * Double.pi * Double(thread) / Double(threads)
            let turn = Double(petals) * angle + shift + (1 - bloom) * .pi
            let middle = Self.ring + (Self.edge - Self.depth - Self.ring) * bloom
            return middle + bloom * Self.depth * cos(turn)
        }

        func path(thread: Int, bloom: Double, in size: CGSize) -> Path {
            let reach = min(size.width, size.height) / 2
            let steps = bloom > 0 ? petals * 36 : 72
            return Path { path in
                path.addLines(
                    (0..<steps).map { step in
                        let angle = 2 * Double.pi * Double(step) / Double(steps)
                        let radius = reach * radius(angle: angle, thread: thread, bloom: bloom)
                        return CGPoint(
                            x: size.width / 2 + radius * cos(angle), y: size.height / 2 + radius * sin(angle))
                    })
                path.closeSubpath()
            }
        }
    }

    private struct SettingsThread: DynamicProperty {
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        private static let widest: CGFloat = 2

        @MainActor var paint: LumenThreadPaint {
            .init(
                tint: ShellTint.color(for: palette), dark: scheme == .dark, plain: contrast == .increased,
                line: min(line, Self.widest))
        }
    }

    private struct SettingsWeaveThreads: View, Animatable {
        let weave: SettingsSpaceWeave
        let paint: LumenThreadPaint
        var bloom: Double

        var animatableData: Double {
            get { bloom }
            set { bloom = newValue }
        }

        var body: some View {
            Canvas { [weave, paint, bloom] context, size in
                let color = paint.ink.opacity(paint.dim).mix(with: paint.tint.opacity(paint.spent), by: bloom)
                let disc = 0.62 + (0.44 - 0.62) * bloom
                let inset = min(size.width, size.height) * (1 - disc) / 2
                for thread in 0..<(bloom > 0 ? weave.threads : 1) {
                    let shade = thread == 0 ? color : color.opacity(min(1, bloom * 2))
                    context.stroke(
                        weave.path(thread: thread, bloom: bloom, in: size), with: .color(shade), style: paint.style())
                }
                context.fill(
                    Path(ellipseIn: CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)),
                    with: .color(Color(uiColor: .secondarySystemFill).mix(with: paint.tint, by: bloom)))
            }
        }
    }

    struct SettingsSpaceMark: View {
        static let open: CGFloat = 124
        private static let beside: CGFloat = 80
        static let folded: CGFloat = 56

        let weave: SettingsSpaceWeave
        let monogram: String
        let selected: Bool
        private let thread = SettingsThread()
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize

        init(weave: SettingsSpaceWeave, monogram: String, selected: Bool) {
            self.weave = weave
            self.monogram = monogram
            self.selected = selected
        }

        var body: some View {
            let open = textSize.isAccessibilitySize ? Self.beside : Self.open
            let side = selected ? open : Self.folded
            ZStack {
                SettingsWeaveThreads(weave: weave, paint: thread.paint, bloom: selected ? 1 : 0)
                Text(verbatim: monogram)
                    .font(Font.allo(.title2, weight: .medium))
                    .dynamicTypeSize(.large)
                    .foregroundStyle(selected ? ShellTint.ink(for: palette) : Color.primary)
                    .scaleEffect(selected ? 1 : 0.68)
            }
            .frame(width: side, height: side)
            .accessibilityHidden(true)
        }
    }

    struct SettingsNewSpaceMark: View {
        private let thread = SettingsThread()

        var body: some View {
            let paint = thread.paint
            Image(systemName: "plus").font(Font.allo(.title3)).dynamicTypeSize(.large)
                .frame(width: SettingsSpaceMark.folded, height: SettingsSpaceMark.folded)
                .background {
                    Circle().inset(by: 3)
                        .stroke(
                            paint.ink.opacity(paint.dim),
                            style: StrokeStyle(
                                lineWidth: paint.weight(), lineCap: .round, dash: LumenThreadPaint.dash))
                }
                .accessibilityHidden(true)
        }
    }
#endif
