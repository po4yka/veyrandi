#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    extension EnvironmentValues {
        /// How far the marks of a tile chart grew in: 0 before the tile first shows, 1 at rest. A chart outside a
        /// tile keeps 1, so it draws its marks at once.
        @Entry var lumenTileGrowth: Double = 1
    }

    extension Lumen {
        /// The palette tint: the emphasis of a tile chart (today, the current month, the goal fill).
        static func tint(_ palette: NativePalette) -> Color {
            Color(ShellTint.assetName(for: palette), bundle: .module)
        }

        /// The delay of the column at this index when the marks of a chart grow in one after another.
        static func growthDelay(_ index: Int) -> Double {
            Double(index) * Motion.seconds(Motion.stagger) * 2
        }
    }

    /// A tile button that reports its press to the tile, so that the whole card scales and not only the button.
    struct LumenTilePressStyle: ButtonStyle {
        @Binding var pressed: Bool

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .onChange(of: configuration.isPressed) { _, isPressed in pressed = isPressed }
        }
    }

    /// The motion and the touch feedback of a bento tile.
    ///
    /// - Press: the card scales to 0.97 with no overshoot, as `LumenPressStyle` does, the color of its subject lights
    ///   the slab, and one soft impact marks the touch. The light is the same shape as the card, so it never leaves
    ///   the edge.
    /// - Growth: the chart marks grow in once, when 15 percent of the tile shows, the same threshold as
    ///   `lumenEntrance()`.
    /// - Reduce Motion: no scale and no growth; the light alone shows the press, and the marks show at rest.
    /// - Increase Contrast: the light is ink, not the subject color, so that the press keeps its contrast.
    private struct LumenTileMotionModifier: ViewModifier {
        let pressed: Bool
        let hue: Color
        @State private var grown = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast

        func body(content: Content) -> some View {
            content
                .environment(\.lumenTileGrowth, grown || reduceMotion ? 1 : 0)
                .overlay {
                    RoundedRectangle(cornerRadius: Lumen.cardRadius, style: .continuous)
                        .fill(contrast == .increased ? Color.primary : hue)
                        .opacity(pressed ? (reduceMotion ? 0.16 : 0.1) : 0)
                        .allowsHitTesting(false)
                }
                .scaleEffect(pressed && !reduceMotion ? 0.97 : 1)
                .animation(Motion.settle(Motion.fast), value: pressed)
                .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: pressed) { _, isPressed in
                    isPressed
                }
                .onScrollVisibilityChange(threshold: 0.15) { visible in
                    guard visible, !grown else { return }
                    withAnimation(Motion.settle(Motion.long)) { grown = true }
                }
        }
    }

    extension View {
        /// The press feedback and the one-time chart growth of a bento tile. `hue` is the color of its subject.
        func lumenTileMotion(pressed: Bool, hue: Color) -> some View {
            modifier(LumenTileMotionModifier(pressed: pressed, hue: hue))
        }
    }
#endif
