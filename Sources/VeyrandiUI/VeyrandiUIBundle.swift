public import Foundation
import VeyrandiPresentation

private final class VeyrandiUIBundleToken {}

extension Bundle {
    public static let veyrandiUI: Bundle =
        VeyrandiTypography.resourceBundle(named: "Veyrandi_VeyrandiUI", near: VeyrandiUIBundleToken.self) ?? .main
}
