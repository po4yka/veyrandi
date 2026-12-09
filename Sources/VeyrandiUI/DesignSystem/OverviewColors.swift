#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct OverviewColors {
        static var secondaryLabel: Color {
            Color("ShellSecondaryLabel", bundle: .module)
        }

        let palette: NativePalette
        var prefix: String {
            ShellTint.assetName(for: palette).replacingOccurrences(of: "Tint", with: "")
        }

        var ink: Color {
            Color(prefix + "ChartInk", bundle: .module)
        }

        var neutral: Color {
            Color(prefix + "ChartNeutral", bundle: .module)
        }

        var positive: Color {
            Color("OverviewPositive", bundle: .module)
        }

        var negative: Color {
            Color("OverviewNegative", bundle: .module)
        }

        static func category(_ category: NativeOverviewCategory) -> Color {
            self.category(category.color)
        }

        static func category(_ color: CategoryColor?) -> Color {
            let role: String
            switch color {
            case .housing: role = "Housing"
            case .eating: role = "Eating"
            case .fees: role = "Fees"
            case .groceries: role = "Groceries"
            case .transport: role = "Transport"
            case .travel: role = "Travel"
            case .subscriptions: role = "Subs"
            case .health: role = "Health"
            case nil: role = "Uncat"
            }
            return Color("OverviewCategory" + role, bundle: .module)
        }
    }
#endif
