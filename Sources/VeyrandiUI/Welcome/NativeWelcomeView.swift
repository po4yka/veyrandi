#if os(iOS)
    public import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    public struct NativeWelcomeView: View {
        private let startOwn: () -> Void
        private let tryExample: () -> Void
        @State private var words = 0.0
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativePalette) private var palette

        public init(startOwn: @escaping () -> Void, tryExample: @escaping () -> Void) {
            self.startOwn = startOwn
            self.tryExample = tryExample
        }

        public var body: some View {
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 0) {
                        WelcomeThread()
                            .frame(height: max(geometry.size.height - words, large ? 160 : 120))
                            .padding(.leading, -geometry.safeAreaInsets.leading)
                            .padding(.trailing, -geometry.safeAreaInsets.trailing)
                        VStack(alignment: .leading, spacing: 28) {
                            name
                            if large { actions }
                        }
                        .padding(.horizontal, Lumen.pageMargin).padding(.vertical, 12)
                        .frame(maxWidth: 568).frame(maxWidth: .infinity)
                        .onGeometryChange(for: Double.self) {
                            $0.size.height
                        } action: {
                            words = $0
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .safeAreaInset(edge: .bottom) {
                if !large { actions.padding(.horizontal, Lumen.pageMargin) }
            }
            .lumenPage()
            .tint(ShellTint.color(for: palette))
        }

        private var large: Bool { textSize.isAccessibilitySize }

        private var name: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: AppIdentity.name).font(Font.allo(.largeTitle, weight: .medium))
                    .accessibilityAddTraits(.isHeader).accessibilityIdentifier("native.welcome.title")
                Text.shell("What you have, where it goes, and the hours of work behind it.")
                    .font(Font.allo(.body)).foregroundStyle(Lumen.secondaryInk)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private var actions: some View {
            VStack(spacing: 4) {
                Button {
                    withAnimation(Motion.fade, startOwn)
                } label: {
                    Text.shell("Start with my data").font(Font.allo(.body, weight: .medium))
                        .foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .lumenPrimaryAction().accessibilityIdentifier("native.welcome.startOwn")
                Button {
                    withAnimation(Motion.fade, tryExample)
                } label: {
                    Text.shell("Try an example").font(Font.allo(.body, weight: .medium))
                        .padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 48).contentShape(.rect)
                }
                .buttonStyle(.borderless).accessibilityIdentifier("native.welcome.example")
            }
            .padding(.vertical, 8).frame(maxWidth: 528)
        }
    }

    private struct WelcomeThread: View {
        @State private var drawn = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            WelcomeThreadMark(progress: drawn || reduceMotion ? 1 : 0)
                .onAppear { withAnimation(Motion.lumen.delay(Motion.seconds(Motion.short))) { drawn = true } }
        }
    }

    private struct WelcomeThreadMark: View, Animatable {
        var progress: Double
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        var animatableData: Double {
            get { progress }
            set { progress = newValue }
        }

        var body: some View {
            let paint = LumenThreadPaint(
                tint: ShellTint.color(for: palette), dark: scheme == .dark, plain: contrast == .increased, line: line)
            Canvas { @Sendable [progress] context, size in
                WelcomeThreadPaths(size: size).draw(paint, progress: progress, in: &context)
            }
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
        }
    }

    nonisolated private struct WelcomeThreadPaths {
        private static let ways = 9
        private static let lit = 1
        private static let split = 0.42

        let size: CGSize

        func draw(_ paint: LumenThreadPaint, progress: Double, in context: inout GraphicsContext) {
            for index in 0..<Self.ways where index != Self.lit {
                context.stroke(
                    path(index).trimmedPath(from: 0, to: progress), with: .color(paint.ink.opacity(paint.dim)),
                    style: paint.style())
            }
            let lit = path(Self.lit).trimmedPath(from: 0, to: progress)
            context.stroke(lit, with: .color(paint.tint), style: paint.style(lit: true))
            if progress < 1, let head = lit.currentPoint { paint.head(at: head, color: paint.tint, in: &context) }
        }

        private func path(_ index: Int) -> Path {
            let side = min(size.width, 560)
            let shift = (CGFloat(index) - CGFloat(Self.ways - 1) / 2) * 3.2
            let place = CGFloat(index) / CGFloat(Self.ways - 1)
            let start = CGPoint(x: -8, y: size.height * 0.7 + shift * 0.4)
            let tied = CGPoint(x: (size.width - side) / 2 + side * Self.split, y: size.height * 0.54 + shift)
            let end = CGPoint(x: size.width + 8, y: size.height * (0.16 + 0.72 * place))
            let near = tied.x - start.x
            let far = end.x - tied.x
            return Path {
                $0.move(to: start)
                $0.addCurve(
                    to: tied, control1: CGPoint(x: start.x + near * 0.45, y: start.y),
                    control2: CGPoint(x: tied.x - near * 0.4, y: tied.y))
                $0.addCurve(
                    to: end, control1: CGPoint(x: tied.x + far * 0.45, y: tied.y),
                    control2: CGPoint(x: tied.x + far * 0.5, y: end.y))
            }
        }
    }
#endif
