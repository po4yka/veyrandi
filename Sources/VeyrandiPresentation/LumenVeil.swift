public import SwiftUI

public struct LumenVeilFill: View {
    let hue: Color?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(hue: Color? = nil) { self.hue = hue }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Lumen.cardRadius, style: .continuous)
        shape.fill(Lumen.surface(reduceTransparency: reduceTransparency))
            .overlay {
                if let hue, contrast != .increased {
                    shape.fill(
                        RadialGradient(
                            colors: [hue.opacity(colorScheme == .light ? 0.16 : 0.22), hue.opacity(0)],
                            center: .topLeading, startRadius: 0, endRadius: 190))
                }
            }
    }
}

public struct LumenVeilEdge: View {
    let lit: Bool
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast

    public init(lit: Bool = true) { self.lit = lit }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Lumen.cardRadius, style: .continuous)
        Group {
            if contrast == .increased {
                shape.strokeBorder(Color.primary.opacity(0.3), lineWidth: 1.5)
            } else if lit {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.primary.opacity(colorScheme == .light ? 0.10 : 0.20),
                            Color.primary.opacity(0.05),
                        ],
                        startPoint: .top, endPoint: .bottom),
                    lineWidth: 1)
            }
        }
        .allowsHitTesting(false)
    }
}

private struct LumenVeilModifier: ViewModifier {
    let padding: CGFloat
    let hue: Color?

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .geometryGroup()
            .background { LumenVeilFill(hue: hue) }
            .overlay { LumenVeilEdge() }
            .contentShape(.rect(cornerRadius: Lumen.cardRadius))
    }
}

extension View {
    public func lumenVeil(padding: CGFloat = Lumen.cardPadding, hue: Color? = nil) -> some View {
        modifier(LumenVeilModifier(padding: padding, hue: hue))
    }
}
