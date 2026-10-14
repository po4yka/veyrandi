#if os(iOS)
    import SwiftUI

    /// The disc with the monogram of a space. The disc scales with the text size.
    ///
    /// The avatar button fills the disc with the tint, because the button is a control. The sidebar header is not a
    /// control, so it uses the neutral fill: the tint marks only controls and selection. The disc is decorative: the
    /// control or the header that holds it names the space.
    struct SpaceMonogram: View {
        /// How the disc is filled.
        enum Fill {
            case tint
            case neutral
        }

        let space: ShellSpace
        var fill: Fill = .tint
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var diameter: CGFloat = 32

        var body: some View {
            Text(verbatim: space.monogram)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(fill == .tint ? ink : Color.primary)
                .frame(width: diameter, height: diameter)
                .background(discStyle, in: Circle())
                .accessibilityHidden(true)
        }

        /// White on the light tint; the dark tint is light, so it needs the dark on-tint ink.
        private var ink: Color {
            ShellTint.ink(for: palette)
        }

        private var discStyle: AnyShapeStyle {
            switch fill {
            case .tint: AnyShapeStyle(.tint)
            case .neutral: AnyShapeStyle(Color(uiColor: .secondarySystemFill))
            }
        }
    }
#endif
