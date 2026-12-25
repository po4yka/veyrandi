#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    extension Lumen {
        enum SidebarRow {
            static let inset: CGFloat = 36
            static let symbolWidth: CGFloat = 28
            static let symbolGap: CGFloat = 10
        }

        static func track(_ ink: Color, in colorScheme: ColorScheme) -> Color {
            card.mix(with: ink, by: NativeChartStyle.trackOpacity(colorScheme), in: .device)
        }
    }

    struct LumenTrack: ShapeStyle {
        let ink: Color

        func resolve(in environment: EnvironmentValues) -> Color {
            Lumen.track(ink, in: environment.colorScheme)
        }
    }
#endif
