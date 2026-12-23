#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeReportRow<Mark: View>: View {
        let title: Text
        var detail: Text?
        @ViewBuilder let mark: Mark
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    title
                    if let detail {
                        detail.font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !textSize.isAccessibilitySize { mark.accessibilityHidden(true) }
            }
        }
    }

    struct NativeReportFlowMark: View {
        let income: Double
        let expense: Double
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                bar(income, strength: 1)
                bar(expense, strength: 0.5)
            }
            .frame(width: 64, alignment: .leading)
            .animation(reduceMotion ? nil : Motion.settle(), value: [income, expense])
        }

        private func bar(_ value: Double, strength: Double) -> some View {
            let share = max(income, expense) > 0 ? value / max(income, expense) : 0
            return Capsule().fill(OverviewColors(palette: palette).ink.opacity(strength))
                .frame(width: max(6, 64 * share), height: 6)
        }
    }

    struct NativeReportPlacesMark: View {
        let shares: [Double]
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            HStack(spacing: 4) {
                ForEach(Array(shares.enumerated()), id: \.offset) { rank, share in
                    let side = max(6, 22 * share.squareRoot())
                    Circle().fill(OverviewColors(palette: palette).ink.opacity(max(0.5, 1 - Double(rank) * 0.17)))
                        .frame(width: side, height: side)
                }
            }
            .frame(width: 64, height: 24, alignment: .trailing)
            .animation(reduceMotion ? nil : Motion.settle(), value: shares)
        }
    }

    struct NativeReportTimeMark: View {
        let fraction: Double

        var body: some View {
            NativeTimeRing(passed: min(max(fraction, 0), 1)).frame(width: 24, height: 24)
        }
    }
#endif
