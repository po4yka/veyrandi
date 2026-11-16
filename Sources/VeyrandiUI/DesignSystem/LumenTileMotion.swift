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

    /// The motion of a bento tile. A press scales the card to 0.97 with no overshoot, as `LumenPressStyle` does.
    /// The chart marks grow in once, when 15 percent of the tile shows, the same threshold as `lumenEntrance()`.
    /// Reduce Motion: no scale and no growth; a press dims the card, and the marks show at rest.
    private struct LumenTileMotionModifier: ViewModifier {
        let pressed: Bool
        @State private var grown = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            content
                .environment(\.lumenTileGrowth, grown || reduceMotion ? 1 : 0)
                .scaleEffect(pressed && !reduceMotion ? 0.97 : 1)
                .opacity(pressed && reduceMotion ? 0.7 : 1)
                .animation(Motion.settle(Motion.fast), value: pressed)
                .onScrollVisibilityChange(threshold: 0.15) { visible in
                    guard visible, !grown else { return }
                    withAnimation(Motion.settle(Motion.long)) { grown = true }
                }
        }
    }

    extension View {
        /// The press scale and the one-time chart growth of a bento tile.
        func lumenTileMotion(pressed: Bool) -> some View {
            modifier(LumenTileMotionModifier(pressed: pressed))
        }
    }
#endif
