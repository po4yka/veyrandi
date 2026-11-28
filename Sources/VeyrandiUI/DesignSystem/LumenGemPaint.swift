public import SwiftUI

extension EnvironmentValues {
    @Entry public var lumenLight = CGVector(dx: 0.26, dy: 0.97)
    @Entry public var lumenGemBoost = 1.0
}

enum LumenGemPaint {
    static let reach: CGFloat = 2.2
    static let floor = 0.35
    static let throwDistance: CGFloat = 0.6

    static func caustic(_ color: Color, peak: Double, far: Double, tile: CGRect, light: CGVector)
        -> GraphicsContext.Shading
    {
        let center = CGPoint(
            x: tile.midX + light.dx * tile.width * throwDistance, y: tile.midY + light.dy * tile.height * throwDistance)
        return .radialGradient(
            Gradient(colors: [color.opacity(peak), color.opacity(far)]), center: center, startRadius: 0,
            endRadius: tile.width * reach)
    }

    static func rim(tile: CGRect, light: CGVector, dark: Bool) -> GraphicsContext.Shading {
        let lit = CGPoint(x: tile.midX - light.dx * tile.width * 0.7, y: tile.midY - light.dy * tile.height * 0.7)
        let far = CGPoint(x: tile.midX + light.dx * tile.width * 0.2, y: tile.midY + light.dy * tile.height * 0.2)
        return .linearGradient(
            Gradient(colors: [.white.opacity(dark ? 0.35 : 0.6), .white.opacity(0)]), startPoint: lit, endPoint: far)
    }
}
