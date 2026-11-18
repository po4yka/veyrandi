#if os(iOS)
    import SwiftUI

    extension EnvironmentValues {
        /// True while the trip card is pressed, so its ground can answer the touch.
        @Entry var lumenTripPressed = false
    }

    /// The ground of the trip card (overview-visual-foundation.md, Trips): an opaque cell in the card color with
    /// a wash of the palette cover color from the corner of its sticker, and an edge that is lit from the top.
    /// The text on it is the system ink, so the card reads as one page with the other slabs in light and in dark
    /// mode. A press makes the wash and the edge stronger. Increase Contrast removes the wash and draws a plain
    /// strong hairline.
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
        /// Puts the content on the ground of the trip card, with the wash of `hue`.
        func lumenTripGround(hue: Color) -> some View {
            modifier(LumenTripGround(hue: hue))
        }
    }

    /// The press of the trip card before its zoom: the card sinks to 0.97 with no overshoot, its ground lights
    /// up, and one soft tap answers the touch. Reduce Motion fades the card and does not scale it.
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

    /// The countdown or the trip day of the trip card: the number in the Lumen figure style and the words of
    /// the same phrase in the secondary ink. The number rolls when it changes; Reduce Motion fades it.
    struct LumenTripCountdown: View {
        let phrase: String.LocalizationValue
        /// The number that leads the phrase; it drives the roll.
        let value: Int
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            Text(
                LumenPhrase.styled(
                    phrase, value: value.formatted(.number.grouping(.never).locale(locale)), locale: locale,
                    base: LumenPhrase.attributes(.subheadline.weight(.medium), Lumen.secondaryInk),
                    lead: LumenPhrase.attributes(
                        Lumen.figureFont(34, weight: .semibold, relativeTo: .title), .primary))
            )
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(value)))
        }
    }
#endif
