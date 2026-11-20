#if os(iOS)
    import SwiftUI

    /// The Lumen slab: an opaque card with a lit top edge. Dark mode has no shadow: the tonal step from the page
    /// and the edge give the depth. Light mode adds a soft two-layer shadow. A `hue` adds a faint wash of that
    /// color from the top leading corner, so a tile shows its subject before its title is read. Increase Contrast
    /// makes the edge a plain strong hairline and removes the wash.
    private struct LumenCardModifier: ViewModifier {
        var padding: CGFloat
        var hue: Color?
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast

        func body(content: Content) -> some View {
            let shape = RoundedRectangle(cornerRadius: Lumen.cardRadius, style: .continuous)
            let light = colorScheme == .light
            let strong = contrast == .increased
            content
                .padding(padding)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background {
                    shape.fill(Lumen.card)
                        .shadow(color: .black.opacity(light ? 0.04 : 0), radius: 1, y: 1)
                        .shadow(color: .black.opacity(light ? 0.07 : 0), radius: 20, y: 10)
                        .overlay {
                            if let hue, !strong {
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
                        } else {
                            // The edge is lit from the top, as a slab under one light.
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

    extension View {
        /// Puts the content on a Lumen slab, with an optional wash of `hue`.
        func lumenCard(padding: CGFloat = Lumen.cardPadding, hue: Color? = nil) -> some View {
            modifier(LumenCardModifier(padding: padding, hue: hue))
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
        /// The color of the subject; the palette tint when nil.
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
