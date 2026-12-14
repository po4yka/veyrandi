#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    nonisolated struct NativeOverviewFlowAnchors: PreferenceKey {
        static var defaultValue: [Int: Anchor<CGRect>] { [:] }
        static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) {
            value.merge(nextValue(), uniquingKeysWith: { _, new in new })
        }
    }

    struct NativeOverviewFlowBands: View {
        let anchors: [Int: Anchor<CGRect>]
        let weights: [Double]
        let source: Color
        var incomeShare = 1.0
        var shortfall: Color = .clear
        let targets: [Color]
        var shown: Int?
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.colorScheme) private var scheme

        private var strength: Double {
            contrast == .increased ? 0.7 : scheme == .dark ? 0.5 : 0.4
        }

        private func sourceColor(at index: Int, total: Double) -> Color {
            let middle = (weights.prefix(index).reduce(0, +) + weights[index] / 2) / total
            return middle <= incomeShare ? source : shortfall
        }

        var body: some View {
            GeometryReader { geometry in
                if let anchor = anchors[0] {
                    let start = geometry[anchor]
                    let total = weights.reduce(0, +)
                    ForEach(weights.indices, id: \.self) { index in
                        if total > 0, weights[index] > 0, let target = anchors[index + 1] {
                            let top = start.minY + start.height * CGFloat(weights.prefix(index).reduce(0, +) / total)
                            let bottom = top + start.height * CGFloat(weights[index] / total)
                            let end = geometry[target]
                            let shape = band(source: start, top: top, bottom: bottom, target: end)
                            shape.fill(
                                Lumen.flowBand(
                                    from: sourceColor(at: index, total: total), to: color(at: index),
                                    strength: strength, start: start.maxX / max(geometry.size.width, 1),
                                    end: end.minX / max(geometry.size.width, 1))
                            )
                            .overlay {
                                if contrast == .increased { shape.stroke(color(at: index), lineWidth: 1) }
                            }
                            .mask(alignment: .leading) {
                                Rectangle()
                                    .frame(width: shown.map { index < $0 } ?? true ? end.maxX - start.maxX : 0)
                                    .offset(x: start.maxX)
                            }
                        }
                    }
                }
            }
            .accessibilityHidden(true).allowsHitTesting(false)
        }

        private func color(at index: Int) -> Color {
            targets.indices.contains(index) ? targets[index] : source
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
