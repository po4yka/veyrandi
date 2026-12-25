import Foundation
public import VeyrandiApplication

public enum SystemSurfacePaletteAsset: String, CaseIterable, Sendable {
    case tint = "Tint"
    case mark = "Mark"
    case solid = "Solid"
    case chartInk = "ChartInk"
    case chartNeutral = "ChartNeutral"
    case coverDeep = "CoverDeep"

    public func name(_ palette: NativePalette) -> String {
        let part = palette == .slate ? "" : palette.rawValue.capitalized
        return "Shell\(part)\(rawValue)"
    }
}
