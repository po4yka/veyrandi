#if os(iOS)
    import SwiftUI

    nonisolated struct NativeOverviewFlowAnchors: PreferenceKey {
        static var defaultValue: [Int: Anchor<CGRect>] { [:] }
        static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) {
            value.merge(nextValue(), uniquingKeysWith: { _, new in new })
        }
    }

    /// The bands from the Income node to each target node. A band leaves the node in the color of its source and
    /// arrives in the color of its target, so the pooled income reads as one body that divides, and each band
    /// says where the money goes. `shown` is the count of bands that show during the ordered reveal; nil shows all.
    struct NativeOverviewFlowBands: View {
        let anchors: [Int: Anchor<CGRect>]
        let weights: [Double]
        let source: Color
        /// The part of the node height that is income; the rest is the shortfall.
        var incomeShare = 1.0
        /// The color of the shortfall part of the node.
        var shortfall: Color = .clear
        let targets: [Color]
        var shown: Int?
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.colorScheme) private var scheme

        /// The band strength at its two ends: soft enough for the labels to lead, stronger with Increase Contrast.
        private var strength: Double {
            contrast == .increased ? 0.7 : scheme == .dark ? 0.5 : 0.4
        }

        /// A band that leaves the shortfall part of the node starts in the shortfall color.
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
                            // No outline at rest: the change of color keeps neighbor bands apart. Increase Contrast
                            // adds an edge in the target color.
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
                                // The reveal wipes each band from the source to its target.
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

        /// A band keeps its full height at the source and narrows to the target node, with soft S curves.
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
