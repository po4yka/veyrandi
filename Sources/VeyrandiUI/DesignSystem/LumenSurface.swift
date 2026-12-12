#if os(iOS)
    import SwiftUI

    struct LumenCardIf: ViewModifier {
        let active: Bool
        func body(content: Content) -> some View {
            if active { content.lumenCard() } else { content }
        }
    }

    private struct LumenCardModifier: ViewModifier {
        var padding: CGFloat
        var hue: Color?
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.lumenOpticsLight) private var optics
        @Environment(\.isPresented) private var isPresented

        func body(content: Content) -> some View {
            let shape = RoundedRectangle(cornerRadius: Lumen.cardRadius, style: .continuous)
            let light = colorScheme == .light
            let strong = contrast == .increased
            let pane = optics.flatMap { $0.presented == isPresented ? $0 : nil }
            content
                .padding(padding)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .geometryGroup()
                .background {
                    Group {
                        if let pane {
                            LumenOpticsSurface(light: pane)
                        } else {
                            shape.fill(Lumen.surface(reduceTransparency: reduceTransparency))
                        }
                    }
                    .overlay {
                        if let hue, !strong, pane == nil {
                            shape.fill(
                                RadialGradient(
                                    colors: [hue.opacity(light ? 0.16 : 0.22), hue.opacity(0)],
                                    center: .topLeading, startRadius: 0, endRadius: 190))
                        }
                    }
                }
                .overlay {
                    Group {
                        if strong {
                            shape.strokeBorder(Color.primary.opacity(0.3), lineWidth: 1.5)
                        } else if pane == nil {
                            shape.strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.primary.opacity(light ? 0.10 : 0.20),
                                        Color.primary.opacity(0.05),
                                    ],
                                    startPoint: .top, endPoint: .bottom),
                                lineWidth: 1)
                        }
                    }
                    .allowsHitTesting(false)
                }
                .contentShape(.rect(cornerRadius: Lumen.cardRadius))
                .modifier(LumenOpticsTouch(pane: pane))
        }
    }

    private struct LumenOpticsTouch: ViewModifier {
        let pane: LumenOpticsLight?
        @Environment(\.lumenOpticsResponses) private var responses

        func body(content: Content) -> some View {
            content.gesture(
                LumenOpticsHold(isEnabled: pane != nil) { point in
                    guard let pane, !pane.stopped else { return }
                    let inset = pane.place.inset
                    responses?.touched(at: SIMD2(point.x + inset.x, point.y + inset.y))
                })
        }
    }

    private struct LumenOpticsHold: UIGestureRecognizerRepresentable {
        let isEnabled: Bool
        let began: (CGPoint) -> Void

        private static let hold = 0.12
        private static let slack = 10.0

        final class Coordinator: NSObject, UIGestureRecognizerDelegate {
            func gestureRecognizer(
                _ gestureRecognizer: UIGestureRecognizer,
                shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
            ) -> Bool {
                true
            }
        }

        func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
            Coordinator()
        }

        func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
            let recognizer = UILongPressGestureRecognizer()
            recognizer.minimumPressDuration = Self.hold
            recognizer.allowableMovement = Self.slack
            recognizer.cancelsTouchesInView = false
            recognizer.delegate = context.coordinator
            return recognizer
        }

        func updateUIGestureRecognizer(_ recognizer: UILongPressGestureRecognizer, context: Context) {
            recognizer.isEnabled = isEnabled
        }

        func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
            if recognizer.state == .began { began(context.converter.location(in: .global)) }
        }
    }

    private struct LumenEntranceModifier: ViewModifier {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize

        private var scales: Bool { !reduceMotion && !textSize.isAccessibilitySize }

        func body(content: Content) -> some View {
            let configuration = ScrollTransitionConfiguration.animated(Motion.settle()).threshold(.visible(0.15))
            return content.scrollTransition(configuration, axis: .vertical) { [scales] view, phase in
                let entering = phase == .bottomTrailing
                return
                    view
                    .opacity(entering ? 0.3 : 1)
                    .scaleEffect(entering && scales ? 0.94 : 1, anchor: .top)
                    .offset(y: entering && scales ? 18 : 0)
            }
        }
    }

    enum LumenFloatingForm: Sendable {
        case line
        case block
    }

    struct LumenFloatingGroup<Content: View>: View {
        var spacing: CGFloat = 8
        @ViewBuilder var content: Content

        var body: some View {
            GlassEffectContainer(spacing: spacing) { content }
        }
    }

    extension View {
        @ViewBuilder func lumenFloating(_ form: LumenFloatingForm) -> some View {
            switch form {
            case .line: glassEffect(.regular, in: .capsule)
            case .block: glassEffect(.regular, in: .rect(cornerRadius: Lumen.rowRadius, style: .continuous))
            }
        }

        func lumenFloating(cornerRadius: CGFloat) -> some View {
            lumenFloating(in: .rect(cornerRadius: cornerRadius))
        }

        func lumenFloating(in shape: some Shape) -> some View {
            background { Color.clear.glassEffect(.regular, in: shape).allowsHitTesting(false) }
        }

        func lumenPrimaryAction() -> some View {
            buttonStyle(.glassProminent)
        }

        func lumenCard(padding: CGFloat = Lumen.cardPadding, hue: Color? = nil) -> some View {
            modifier(LumenCardModifier(padding: padding, hue: hue))
        }

        func lumenEntrance() -> some View {
            modifier(LumenEntranceModifier())
        }
    }

    struct LumenPressStyle: ButtonStyle {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
                .opacity(configuration.isPressed && reduceMotion ? 0.7 : 1)
                .animation(Motion.settle(Motion.fast), value: configuration.isPressed)
        }
    }

    extension ButtonStyle where Self == LumenPressStyle {
        static var lumenPress: LumenPressStyle { LumenPressStyle() }
    }

    struct LumenCardHeader: View {
        let title: LocalizedStringKey
        var symbol: String?
        var showsChevron = true
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            HStack(spacing: 10) {
                if let symbol, !textSize.isAccessibilitySize { LumenBadge(symbol: symbol) }
                Text(title, bundle: .module)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if showsChevron {
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Lumen.secondaryInk)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }

    }

    struct LumenBadge: View {
        let symbol: String
        var hue: Color?
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorSchemeContrast) private var contrast
        @ScaledMetric(relativeTo: .subheadline) private var side: CGFloat = 30

        var body: some View {
            let tint = hue ?? Color(ShellTint.assetName(for: palette), bundle: .module)
            Image(systemName: symbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: side, height: side)
                .background(
                    tint.opacity(contrast == .increased ? 0.26 : 0.16), in: .circle
                )
                .accessibilityHidden(true)
        }
    }
#endif
