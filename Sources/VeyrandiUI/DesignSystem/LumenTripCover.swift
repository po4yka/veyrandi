#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    extension EnvironmentValues {
        @Entry var lumenTripPressed = false
    }

    private struct LumenTripGround: ViewModifier {
        let hue: Color
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.lumenTripPressed) private var pressed

        func body(content: Content) -> some View {
            let shape = RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous)
            let light = colorScheme == .light
            let strong = contrast == .increased
            content
                .background {
                    shape.fill(Lumen.card.mix(with: hue, by: strong ? 0 : (light ? 0.07 : 0.14)))
                        .overlay {
                            if !strong {
                                shape.fill(
                                    RadialGradient(
                                        colors: [
                                            hue.opacity((light ? 0.20 : 0.30) + (pressed ? 0.10 : 0)), hue.opacity(0),
                                        ],
                                        center: .topTrailing, startRadius: 0, endRadius: 260))
                            }
                        }
                }
                .overlay {
                    Group {
                        if strong {
                            shape.strokeBorder(Color.primary.opacity(0.3), lineWidth: 1.5)
                        } else {
                            shape.strokeBorder(
                                LinearGradient(
                                    colors: [
                                        hue.opacity(pressed ? 0.75 : 0.40),
                                        Color.primary.opacity(light ? 0.06 : 0.08),
                                    ],
                                    startPoint: .top, endPoint: .bottom),
                                lineWidth: 1)
                        }
                    }
                    .allowsHitTesting(false)
                }
        }
    }

    extension View {
        func lumenTripGround(hue: Color) -> some View {
            modifier(LumenTripGround(hue: hue))
        }
    }

    struct LumenTripPressStyle: ButtonStyle {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .environment(\.lumenTripPressed, configuration.isPressed)
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
                .opacity(configuration.isPressed && reduceMotion ? 0.7 : 1)
                .animation(Motion.settle(Motion.fast), value: configuration.isPressed)
                .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: configuration.isPressed) { $1 }
        }
    }

    extension ButtonStyle where Self == LumenTripPressStyle {
        static var lumenTripPress: LumenTripPressStyle { LumenTripPressStyle() }
    }

    struct LumenTripCountdown: View {
        let phrase: String.LocalizationValue
        let value: Int
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            Text(
                LumenPhrase.styled(
                    phrase, value: value.formatted(.number.grouping(.never).locale(locale)), locale: locale,
                    base: LumenPhrase.attributes(Font.allo(.subheadline, weight: .medium), Lumen.secondaryInk),
                    lead: LumenPhrase.attributes(
                        Lumen.figureFont(34, weight: .semibold, relativeTo: .title), .primary))
            )
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(value)))
        }
    }
#endif
