import SwiftUI

/// Readable status for caller-owned work. Removing this row never waits for motion.
public struct ThinkingOrbStatusRow: View {
    private let state: ThinkingOrbState
    private let label: LocalizedStringResource
    private let isActive: Bool
    private let onCancel: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale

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
        if dynamicTypeSize.isAccessibilitySize {
            vertical
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    status.fixedSize(horizontal: true, vertical: false)
                    cancel
                }
                vertical
            }
        }
    }

    private var status: some View {
        var localized = label
        localized.locale = locale
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            ThinkingOrb(state: state, size: .inline, isActive: isActive)
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
            Text(localized)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("orb.status")
        }
    }

    private var vertical: some View {
        VStack(alignment: .leading, spacing: 8) {
            status
            cancel
        }
    }

    @ViewBuilder
    private var cancel: some View {
        if let onCancel {
            Button(action: onCancel) {
                Text("Cancel", bundle: VeyrandiTypography.localizationBundle)
                    .frame(minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("orb.cancel")
        }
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
