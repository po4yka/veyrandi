#if os(iOS)
    import SwiftUI

    /// The opaque Lumen card: the card color, a hairline, and in light mode a soft two-layer shadow. Dark mode has
    /// no shadow: tonal steps and the hairline give the depth. Increase Contrast doubles the hairline.
    private struct LumenCardModifier: ViewModifier {
        var padding: CGFloat
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast

        func body(content: Content) -> some View {
            let shape = RoundedRectangle(cornerRadius: Lumen.cardRadius, style: .continuous)
            let light = colorScheme == .light
            content
                .padding(padding)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background {
                    shape.fill(Lumen.card)
                        .shadow(color: .black.opacity(light ? 0.04 : 0), radius: 1, y: 1)
                        .shadow(color: .black.opacity(light ? 0.06 : 0), radius: 16, y: 8)
                }
                .overlay {
                    shape.strokeBorder(
                        Color.primary.opacity(contrast == .increased ? 0.24 : (light ? 0.07 : 0.10)),
                        lineWidth: contrast == .increased ? 1.5 : 1
                    )
                    .allowsHitTesting(false)
                }
                .contentShape(.rect(cornerRadius: Lumen.cardRadius))
        }
    }

    /// A card enters the viewport from a small scale at the bottom edge. Reduce Motion and an accessibility text size
    /// do not scale; the card only fades.
    private struct LumenEntranceModifier: ViewModifier {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize

        /// At an accessibility text size a card is taller than the screen, so it only fades and keeps its frame.
        private var scales: Bool { !reduceMotion && !textSize.isAccessibilitySize }

        func body(content: Content) -> some View {
            // A card counts as entered when 15 percent of it shows, so that a tall card at a large text size is never
            // left faded on screen.
            let configuration = ScrollTransitionConfiguration.animated(Motion.settle()).threshold(.visible(0.15))
            return content.scrollTransition(configuration, axis: .vertical) { view, phase in
                let entering = phase == .bottomTrailing
                return
                    view
                    .opacity(entering ? 0.35 : 1)
                    .scaleEffect(entering && scales ? 0.96 : 1, anchor: .top)
            }
        }
    }

    extension View {
        /// Puts the content on an opaque Lumen card.
        func lumenCard(padding: CGFloat = Lumen.cardPadding) -> some View {
            modifier(LumenCardModifier(padding: padding))
        }

        /// The soft lift of the lead plate over the Lumen light.
        func lumenPlateShadow() -> some View {
            shadow(color: .black.opacity(0.08), radius: 24, y: 12)
        }

        /// The scroll-driven entrance of a Lumen card.
        func lumenEntrance() -> some View {
            modifier(LumenEntranceModifier())
        }
    }

    /// A pressed card or row scales to 0.97 with no overshoot, so the touch reads as a physical press.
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

    /// The header of a Lumen card: a tinted symbol badge and the title. A chevron shows that the header opens a
    /// detail.
    struct LumenCardHeader: View {
        let title: LocalizedStringKey
        var symbol: String?
        var showsChevron = true
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            HStack(spacing: 10) {
                // At an accessibility text size the title needs the width; the badge is decorative.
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

    /// A symbol on a soft tinted square: the identity mark of a card. It is decorative to VoiceOver.
    struct LumenBadge: View {
        let symbol: String
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorSchemeContrast) private var contrast
        @ScaledMetric(relativeTo: .subheadline) private var side: CGFloat = 28

        var body: some View {
            let tint = Color(ShellTint.assetName(for: palette), bundle: .module)
            Image(systemName: symbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: side, height: side)
                .background(
                    tint.opacity(contrast == .increased ? 0.24 : 0.13), in: .rect(cornerRadius: 9, style: .continuous)
                )
                .accessibilityHidden(true)
        }
    }
#endif
