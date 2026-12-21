#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenRowPressStyle: ButtonStyle {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .background {
                    RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous)
                        .fill(contrast == .increased ? AnyShapeStyle(.fill.secondary) : AnyShapeStyle(.fill.tertiary))
                        .padding(.horizontal, -10)
                        .opacity(configuration.isPressed ? 1 : 0)
                }
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
                .animation(Motion.settle(Motion.fast), value: configuration.isPressed)
        }
    }

    extension ButtonStyle where Self == LumenRowPressStyle {
        static var lumenRowPress: LumenRowPressStyle { LumenRowPressStyle() }
    }

    struct LumenDueChip: View {
        let text: String
        var near = false
        @Environment(\.colorSchemeContrast) private var contrast

        var body: some View {
            Text(verbatim: text)
                .font(Font.allo(.footnote, weight: .medium))
                .foregroundStyle(near ? AnyShapeStyle(.tint) : AnyShapeStyle(Lumen.secondaryInk))
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(
                    near
                        ? AnyShapeStyle(.tint.opacity(contrast == .increased ? 0.24 : 0.14))
                        : AnyShapeStyle(.fill.tertiary),
                    in: .capsule)
        }
    }

    struct LumenColumnLight: View {
        @Environment(\.colorSchemeContrast) private var contrast

        var body: some View {
            if contrast != .increased {
                LinearGradient(
                    colors: [.white.opacity(0.28), .white.opacity(0)], startPoint: .top, endPoint: .center
                )
                .allowsHitTesting(false)
            }
        }
    }
#endif
