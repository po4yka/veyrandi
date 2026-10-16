#if os(iOS)
    import SwiftUI

    nonisolated struct NativeOverviewFlowAnchors: PreferenceKey {
        static var defaultValue: [Int: Anchor<CGRect>] { [:] }
        static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) {
            value.merge(nextValue(), uniquingKeysWith: { _, new in new })
        }
    }

    struct NativeOverviewFlowBands: View {
        let anchors: [Int: Anchor<CGRect>]
        let weights: [Double]
        let color: Color
        var body: some View {
            GeometryReader { geometry in
                if let anchor = anchors[0] {
                    let source = geometry[anchor]
                    let total = weights.reduce(0, +)
                    ForEach(weights.indices, id: \.self) { index in
                        if total > 0, weights[index] > 0, let target = anchors[index + 1] {
                            let top = source.minY + source.height * CGFloat(weights.prefix(index).reduce(0, +) / total)
                            let bottom = top + source.height * CGFloat(weights[index] / total)
                            band(source: source, top: top, bottom: bottom, target: geometry[target])
                                .fill(color)
                        }
                    }
                }
            }
            .accessibilityHidden(true).allowsHitTesting(false)
        }

        private func band(source: CGRect, top: CGFloat, bottom: CGFloat, target: CGRect) -> Path {
            let middle = (source.maxX + target.minX) / 2
            return Path { path in
                path.move(to: .init(x: source.maxX, y: top))
                path.addCurve(
                    to: .init(x: target.minX, y: target.minY),
                    control1: .init(x: middle, y: top), control2: .init(x: middle, y: target.minY))
                path.addLine(to: .init(x: target.minX, y: target.maxY))
                path.addCurve(
                    to: .init(x: source.maxX, y: bottom),
                    control1: .init(x: middle, y: target.maxY), control2: .init(x: middle, y: bottom))
                path.closeSubpath()
            }
        }
    }
#endif
