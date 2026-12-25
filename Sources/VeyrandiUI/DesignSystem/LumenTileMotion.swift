#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    extension EnvironmentValues {
        @Entry var lumenTileGrowth: Double = 1
    }

    extension Lumen {
        static func tint(_ palette: NativePalette) -> Color {
            Color(ShellTint.markAssetName(for: palette), bundle: .presentation)
        }

        static func growthDelay(_ index: Int) -> Double {
            Double(index) * Motion.seconds(Motion.stagger) * 2
        }
    }

    struct LumenTilePressStyle: ButtonStyle {
        @Binding var pressed: Bool

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .onChange(of: configuration.isPressed) { _, isPressed in pressed = isPressed }
        }
    }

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
        func lumenTileMotion(pressed: Bool, hue: Color) -> some View {
            modifier(LumenTileMotionModifier(pressed: pressed, hue: hue))
        }
    }
#endif
