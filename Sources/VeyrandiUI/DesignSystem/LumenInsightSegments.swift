#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenInsightSegments: View {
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
                LumenSegmentsShape(progress: progress)
                    .fill(Color(ShellTint.assetName(for: palette), bundle: .presentation))
                    .opacity(reduceMotion && !appeared ? 0 : 1)
                    .id(reduceMotion ? filled : 0)
                    .transition(.opacity)
            }
            .frame(height: min(height, 24))
            .animation(reduceMotion ? Motion.fade : Motion.settle(Motion.lumenDuration), value: appeared)
            .animation(reduceMotion ? Motion.fade : Motion.settle(), value: filled)
            .onAppear { appeared = true }
            .accessibilityHidden(true)
        }
    }

    struct LumenSegmentsShape: Shape {
        var progress: Double
        var count = LumenInsightSegments.count
        var gap: CGFloat = 3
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
