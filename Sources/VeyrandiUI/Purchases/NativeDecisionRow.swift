#if os(iOS)
    import SwiftUI

    struct NativeDecisionRow: Layout {
        var spacing: CGFloat = 12

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
            let width: CGFloat = proposal.width ?? rowWidth(subviews)
            if fitsInRow(subviews, width: width) {
                let item = ProposedViewSize(width: itemWidth(subviews, width: width), height: nil)
                return CGSize(width: width, height: subviews.map { $0.sizeThatFits(item).height }.max() ?? 0)
            }
            let item = ProposedViewSize(width: width, height: nil)
            let heights: [CGFloat] = subviews.map { $0.sizeThatFits(item).height }
            return CGSize(width: width, height: heights.reduce(0, +) + spacing * CGFloat(max(subviews.count - 1, 0)))
        }

        func placeSubviews(
            in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void
        ) {
            if fitsInRow(subviews, width: bounds.width) {
                let width: CGFloat = itemWidth(subviews, width: bounds.width)
                for (index, subview) in subviews.enumerated() {
                    let left: CGFloat = bounds.minX + CGFloat(index) * (width + spacing)
                    subview.place(
                        at: CGPoint(x: left, y: bounds.minY),
                        proposal: ProposedViewSize(width: width, height: bounds.height))
                }
                return
            }
            var top: CGFloat = bounds.minY
            for subview in subviews {
                let item = ProposedViewSize(width: bounds.width, height: nil)
                subview.place(at: CGPoint(x: bounds.minX, y: top), proposal: item)
                top += subview.sizeThatFits(item).height + spacing
            }
        }

        private func fitsInRow(_ subviews: Subviews, width: CGFloat) -> Bool {
            rowWidth(subviews) <= width
        }

        private func rowWidth(_ subviews: Subviews) -> CGFloat {
            let widest: CGFloat = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
            return widest * CGFloat(subviews.count) + spacing * CGFloat(max(subviews.count - 1, 0))
        }

        private func itemWidth(_ subviews: Subviews, width: CGFloat) -> CGFloat {
            (width - spacing * CGFloat(max(subviews.count - 1, 0))) / CGFloat(max(subviews.count, 1))
        }
    }
#endif
