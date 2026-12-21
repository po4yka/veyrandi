public import SwiftUI

public struct LumenVeilEdge: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast

    public init() {}

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Lumen.cardRadius, style: .continuous)
        Group {
            if contrast == .increased {
                shape.strokeBorder(Color.primary.opacity(0.3), lineWidth: 1.5)
            } else {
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
