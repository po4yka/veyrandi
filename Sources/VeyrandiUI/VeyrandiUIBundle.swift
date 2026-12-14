public import Foundation
import VeyrandiPresentation

extension Bundle {
    public static let veyrandiUI: Bundle = VeyrandiTypography.resourceBundle(named: "Veyrandi_VeyrandiUI") ?? .main
}
