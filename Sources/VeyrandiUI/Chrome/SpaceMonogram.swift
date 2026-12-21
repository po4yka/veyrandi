#if os(iOS)
    import SwiftUI

    struct SpaceMonogram: View {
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
                .font(Font.allo(.subheadline, weight: .medium))
                .foregroundStyle(fill == .tint ? ink : Color.primary)
                .frame(width: diameter, height: diameter)
                .background(discStyle, in: Circle())
                .accessibilityHidden(true)
        }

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
