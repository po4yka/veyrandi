#if os(iOS)
    import SwiftUI

    /// A pressed row inside a Lumen card: a raised cell shows under the row and the row scales to 0.98 with no
    /// overshoot. The cell reaches 10 pt into the card padding, so the row content keeps its margin. Reduce Motion
    /// keeps the cell and does not scale.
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

    /// The date cue of a row: a short capsule such as "Tomorrow" or "In 3 days". A near cue takes the tint, so the
    /// payment that is due first reads first; the words carry the meaning, the color does not.
    struct LumenDueChip: View {
        let text: String
        /// Today or tomorrow.
        var near = false
        @Environment(\.colorSchemeContrast) private var contrast

        var body: some View {
            Text(verbatim: text)
                .font(.caption.weight(.semibold))
                .foregroundStyle(near ? AnyShapeStyle(.tint) : AnyShapeStyle(Lumen.secondaryInk))
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(
                    near
                        ? AnyShapeStyle(.tint.opacity(contrast == .increased ? 0.24 : 0.14))
                        : AnyShapeStyle(.fill.tertiary),
                    in: .capsule)
        }
    }

    /// The light on a stacked chart column: a soft highlight from the cap to the middle, over the colors of the
    /// parts, so that the column reads as one lit object. Increase Contrast shows the plain colors.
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
