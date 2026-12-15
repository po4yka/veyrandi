#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct OverviewColors {
        static var secondaryLabel: Color {
            Color("ShellSecondaryLabel", bundle: .presentation)
        }

        let palette: NativePalette
        var prefix: String {
            ShellTint.assetName(for: palette).replacingOccurrences(of: "Tint", with: "")
        }

        var ink: Color {
            Color(prefix + "ChartInk", bundle: .presentation)
        }

        var neutral: Color {
            Color(prefix + "ChartNeutral", bundle: .presentation)
        }

        var positive: Color {
            Color("OverviewPositive", bundle: .presentation)
        }

        var negative: Color {
            Color("OverviewNegative", bundle: .presentation)
        }

        static func category(_ category: NativeOverviewCategory) -> Color {
            self.category(category.color)
        }

        static func category(_ color: CategoryColor?) -> Color {
            Lumen.category(color)
        }
    }
#endif
