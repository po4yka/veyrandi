#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    nonisolated struct NativeOverviewBlockSpans: LayoutValueKey {
        static let defaultValue = false
    }

    struct NativeOverviewBlockLayout: Layout {
        let minimumColumn: CGFloat
        let spacing: CGFloat

        private func flow(width: CGFloat, subviews: Subviews) -> (frames: [CGRect?], height: CGFloat) {
            NativeBlockFlow.frames(
                width: width, minimumColumn: minimumColumn, spacing: spacing,
                blocks: subviews.map { subview in
                    .init(spans: subview[NativeOverviewBlockSpans.self]) { width in
                        subview.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
                    }
                })
        }

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let width = proposal.replacingUnspecifiedDimensions().width
            return CGSize(width: width, height: flow(width: width, subviews: subviews).height)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            for (subview, frame) in zip(subviews, flow(width: bounds.width, subviews: subviews).frames) {
                guard let frame else { continue }
                subview.place(
                    at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                    anchor: .topLeading, proposal: ProposedViewSize(frame.size))
            }
        }
    }

#endif
