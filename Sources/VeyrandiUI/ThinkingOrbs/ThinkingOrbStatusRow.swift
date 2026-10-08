import SwiftUI

/// Readable status for caller-owned work. Removing this row never waits for motion.
public struct ThinkingOrbStatusRow: View {
    private let state: ThinkingOrbState
    private let label: LocalizedStringResource
    private let isActive: Bool
    private let onCancel: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    /// Distance from the first baseline to the orb center. It follows the body text size.
    @ScaledMetric(relativeTo: .body) private var orbBaselineOffset = 5.0

    public init(
        state: ThinkingOrbState, label: LocalizedStringResource, isActive: Bool = true,
        onCancel: (() -> Void)? = nil
    ) {
        self.state = state
        self.label = label
        self.isActive = isActive
        self.onCancel = onCancel
    }

    public var body: some View {
        // One layout keeps one orb identity, so a layout change does not reset its phase.
        OrbStatusLayout(accessibilitySize: dynamicTypeSize.isAccessibilitySize) {
            status
            cancel
        }
    }

    private var status: some View {
        var localized = label
        localized.locale = locale
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            ThinkingOrb(state: state, size: .inline, isActive: isActive)
                .alignmentGuide(.firstTextBaseline) { [orbBaselineOffset] in
                    $0[VerticalAlignment.center] + orbBaselineOffset
                }
            Text(localized)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("orb.status")
        }
    }

    @ViewBuilder
    private var cancel: some View {
        if let onCancel {
            Button(action: onCancel) {
                Text("Cancel", bundle: VeyrandiTypography.localizationBundle)
            }
            .buttonStyle(.bordered)
            // The large native size is at least 44 points tall at every text size.
            .controlSize(.large)
            .accessibilityIdentifier("orb.cancel")
        }
    }
}

/// Places Cancel after the status when both fit on one line, and below it otherwise.
struct OrbStatusLayout: Layout {
    static let horizontalSpacing: CGFloat = 12
    static let verticalSpacing: CGFloat = 8

    var accessibilitySize: Bool

    static func isHorizontal(width: CGFloat?, status: CGFloat, cancel: CGFloat, accessibilitySize: Bool) -> Bool {
        guard !accessibilitySize else { return false }
        guard let width else { return true }
        return status + horizontalSpacing + cancel <= width
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrangement(width: proposal.width, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let placements = arrangement(width: proposal.width ?? bounds.width, subviews: subviews).placements
        for (subview, placement) in zip(subviews, placements) {
            subview.place(
                at: CGPoint(x: bounds.minX + placement.origin.x, y: bounds.minY + placement.origin.y),
                proposal: ProposedViewSize(placement.size))
        }
    }

    private func arrangement(width: CGFloat?, subviews: Subviews) -> (size: CGSize, placements: [CGRect]) {
        guard let status = subviews.first else { return (.zero, []) }
        let wrapping = ProposedViewSize(width: width, height: nil)
        guard subviews.count > 1 else {
            let size = status.sizeThatFits(wrapping)
            return (size, [CGRect(origin: .zero, size: size)])
        }
        let cancel = subviews[1]
        let line = status.sizeThatFits(.unspecified)
        let button = cancel.sizeThatFits(.unspecified)
        let horizontal = Self.isHorizontal(
            width: width, status: line.width, cancel: button.width, accessibilitySize: accessibilitySize)
        if horizontal {
            let height = max(line.height, button.height)
            return (
                CGSize(width: line.width + Self.horizontalSpacing + button.width, height: height),
                [
                    CGRect(origin: CGPoint(x: 0, y: (height - line.height) / 2), size: line),
                    CGRect(
                        origin: CGPoint(x: line.width + Self.horizontalSpacing, y: (height - button.height) / 2),
                        size: button),
                ]
            )
        }
        let text = status.sizeThatFits(wrapping)
        let below = cancel.sizeThatFits(wrapping)
        return (
            CGSize(width: max(text.width, below.width), height: text.height + Self.verticalSpacing + below.height),
            [
                CGRect(origin: .zero, size: text),
                CGRect(origin: CGPoint(x: 0, y: text.height + Self.verticalSpacing), size: below),
            ]
        )
    }
}

#Preview("Localized processing status") {
    ThinkingOrbStatusRow(
        state: .searching,
        label: LocalizedStringResource(
            "Processing preview", bundle: .atURL(VeyrandiTypography.localizationBundle.bundleURL))
    ) {}
    .padding()
}
