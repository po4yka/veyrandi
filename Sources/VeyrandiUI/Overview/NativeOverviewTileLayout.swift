#if os(iOS)
    import SwiftUI

    /// The tiles of one strip of the Overview: equal columns that fit the width, in rows of equal height.
    struct NativeOverviewTileLayout: Layout {
        let minimumWidth: CGFloat
        var maximumColumns = Int.max
        let singleColumn: Bool
        private let spacing: CGFloat = 12

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            arrangement(width: proposal.width, subviews: subviews).size
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            let frames = arrangement(width: bounds.width, subviews: subviews).frames
            for (subview, frame) in zip(subviews, frames) {
                subview.place(
                    at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                    anchor: .topLeading, proposal: ProposedViewSize(frame.size))
            }
        }

        private func arrangement(width proposed: CGFloat?, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
            guard !subviews.isEmpty else { return (.zero, []) }
            let width = proposed.flatMap { $0.isFinite ? max(0, $0) : nil } ?? minimumWidth
            let fitting = NativeBlockFlow.columns(
                width: width, minimum: minimumWidth, spacing: spacing, limit: min(subviews.count, maximumColumns))
            let columns = singleColumn ? 1 : fitting
            let cellWidth = max(0, (width - CGFloat(columns - 1) * spacing) / CGFloat(columns))
            let sizes = subviews.map { $0.sizeThatFits(ProposedViewSize(width: cellWidth, height: nil)) }
            var frames: [CGRect] = []
            var rowY: CGFloat = 0
            for start in stride(from: 0, to: subviews.count, by: columns) {
                let end = min(start + columns, subviews.count)
                let height = sizes[start..<end].map(\.height).max() ?? 0
                for index in start..<end {
                    frames.append(
                        CGRect(
                            x: CGFloat(index - start) * (cellWidth + spacing), y: rowY,
                            width: cellWidth, height: height))
                }
                rowY += height + spacing
            }
            return (CGSize(width: width, height: max(0, rowY - spacing)), frames)
        }
    }
#endif
