import Foundation
public import VeyrandiApplication

/// The palette colors of system surfaces, from the asset catalog of this module. The default palette has no name
/// part. The extension reads them by name, because it has only the palette from its snapshot.
public enum SystemSurfacePaletteAsset: String, CaseIterable, Sendable {
    case tint = "Tint"
    case chartInk = "ChartInk"
    case chartNeutral = "ChartNeutral"
    case coverDeep = "CoverDeep"

    public func name(_ palette: NativePalette) -> String {
        let part = palette == .slate ? "" : palette.rawValue.capitalized
        return "Shell\(part)\(rawValue)"
    }
}
