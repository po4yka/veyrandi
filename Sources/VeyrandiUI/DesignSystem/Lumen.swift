#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    extension Lumen {
        static func track(_ ink: Color, in colorScheme: ColorScheme) -> Color {
            card.mix(with: ink, by: NativeChartStyle.trackOpacity(colorScheme), in: .device)
        }

        static func columnFill(_ color: Color, plain: Bool = false) -> LinearGradient {
            LinearGradient(colors: [color, color.opacity(plain ? 1 : 0.5)], startPoint: .top, endPoint: .bottom)
        }
    }

    struct LumenTrack: ShapeStyle {
        let ink: Color

        func resolve(in environment: EnvironmentValues) -> Color {
            Lumen.track(ink, in: environment.colorScheme)
        }
    }

    extension LumenMood {
        func arc(tint: Color) -> [Color] {
            switch self {
            case .surplus:
                [Color("LumenArcSurplusB", bundle: .presentation), Color("LumenArcSurplusA", bundle: .presentation)]
            case .deficit:
                [Color("LumenArcDeficitB", bundle: .presentation), Color("LumenArcDeficitA", bundle: .presentation)]
            case .neutral, .life: [tint, tint]
            }
        }
    }
#endif
