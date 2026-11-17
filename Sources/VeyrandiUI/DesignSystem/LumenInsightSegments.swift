#if os(iOS)
    import SwiftUI

    /// The segmented hours bar of the work-time fact (overview-visual-foundation.md, Insight). Ten equal
    /// segments are the paid hours of the pay period; each segment is a tenth, and a wider gap after the fifth
    /// marks the half, so the share reads without a count. The tint fills the segments up to the hours of the
    /// purchase. A missing share draws dashed segments, hidden amounts draw plain segments, and neither has a
    /// fill. The value is geometry only; the hours figure and the share line carry the values. The fill sweeps
    /// once from the first segment when the bar appears and settles to a new value; Reduce Motion fades the fill
    /// in and changes it without a sweep.
    struct LumenInsightSegments: View {
        /// The hours over the paid hours, in 0...1; `nil` when the share is unavailable.
        let fraction: Double?
        nonisolated static let count = 10
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .body) private var height: CGFloat = 18
        @State private var appeared = false

        var body: some View {
            let colors = OverviewColors(palette: palette)
            let track = colors.ink.opacity(NativeChartStyle.trackOpacity(scheme) * (contrast == .increased ? 2 : 1))
            let filled = hidden ? 0 : min(1, max(0, fraction ?? 0)) * Double(Self.count)
            let progress = reduceMotion || appeared ? filled : 0
            ZStack {
                if fraction == nil, !hidden {
                    LumenSegmentsShape(progress: Double(Self.count))
                        .stroke(track, style: .init(lineWidth: 1, dash: [3, 3]))
                } else {
                    LumenSegmentsShape(progress: Double(Self.count)).fill(track)
                }
                // Reduce Motion gives a new value a new fill identity, so the change is a cross-fade, not a sweep.
                LumenSegmentsShape(progress: progress)
                    .fill(Color(ShellTint.assetName(for: palette), bundle: .module))
                    .opacity(reduceMotion && !appeared ? 0 : 1)
                    .id(reduceMotion ? filled : 0)
                    .transition(.opacity)
            }
            // The bar grows with the text, up to a height that keeps it a bar.
            .frame(height: min(height, 24))
            .animation(reduceMotion ? Motion.fade : Motion.settle(Motion.lumenDuration), value: appeared)
            .animation(reduceMotion ? Motion.fade : Motion.settle(), value: filled)
            .onAppear { appeared = true }
            .accessibilityHidden(true)
        }
    }

    /// Ten rounded segments, filled up to `progress` segments. A fixed gap separates the segments and a wider
    /// gap separates the two halves. A part of a segment fills from its leading edge.
    struct LumenSegmentsShape: Shape {
        var progress: Double
        var count = LumenInsightSegments.count
        var gap: CGFloat = 3
        /// The gap between the two halves.
        var halfGap: CGFloat = 9

        var animatableData: Double {
            get { progress }
            set { progress = newValue }
        }

        func path(in rect: CGRect) -> Path {
            var path = Path()
            let extra = halfGap - gap
            let segment = (rect.width - gap * CGFloat(count - 1) - extra) / CGFloat(count)
            guard segment > 0 else { return path }
            let radius = min(5, rect.height / 2, segment / 2)
            for index in 0..<count {
                let part = min(1, max(0, progress - Double(index)))
                guard part > 0 else { break }
                let leading = rect.minX + CGFloat(index) * (segment + gap) + (index >= count / 2 ? extra : 0)
                let width = segment * CGFloat(part)
                path.addRoundedRect(
                    in: CGRect(x: leading, y: rect.minY, width: width, height: rect.height),
                    cornerSize: CGSize(width: min(radius, width / 2), height: radius),
                    style: .continuous)
            }
            return path
        }
    }
#endif
