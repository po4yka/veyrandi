#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetBar: View {
        let shares: NativeBudgetBarShares
        let style: Style
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?

        enum Style {
            case row, lead

            var height: CGFloat { self == .lead ? 14 : 8 }
            var bleeds: Bool { self == .lead }
        }

        private var height: CGFloat { style.height }

        init(shares: NativeBudgetBarShares, style: Style = .row) {
            self.shares = shares
            self.style = style
        }

        fileprivate var colors: OverviewColors { .init(palette: palette) }
        private var track: Color { colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)) }
        private var fillColor: Color {
            shares.category == nil ? colors.ink : OverviewColors.category(shares.color)
        }
        private var isDashed: Bool { !hidden && [.incomplete, .unavailable].contains(shares.status) }

        var body: some View {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    if isDashed {
                        Capsule().strokeBorder(track, style: .init(lineWidth: 1, dash: [3, 3]))
                    } else {
                        Capsule().fill(track)
                    }
                    if !hidden { marks(width: geometry.size.width) }
                }
            }
            .frame(height: height)
            .animation(reduceMotion ? nil : Motion.settle(), value: shares)
            .animation(reduceMotion || hidden ? nil : Motion.fade, value: hidden)
            .accessibilityHidden(true)
        }

        private func marks(width: CGFloat) -> some View {
            let segments = shares.segments(
                width: Double(width), cap: Double(height), gap: Double(NativeChartStyle.segmentGap))
            return ZStack(alignment: .leading) {
                if let limit = segments.limit { Capsule().fill(fillColor).frame(width: CGFloat(limit)) }
                overflowPart(width: CGFloat(segments.overflow ?? 0))
            }
        }
    }

    extension NativeBudgetBar {
        fileprivate func overflowPart(width: CGFloat) -> some View {
            bleeding(
                ZStack {
                    if width > 0 { Capsule().fill(colors.negative) }
                }
                .frame(width: width, height: height),
                width: width
            )
            .frame(maxWidth: .infinity, alignment: .trailing)
        }

        @ViewBuilder private func bleeding(_ part: some View, width: CGFloat) -> some View {
            if style.bleeds {
                part.inkBleedOnFlip(
                    status: shares.status, size: CGSize(width: width, height: height),
                    afterSave: ledger?.justSaved == true)
            } else {
                part
            }
        }
    }

    struct NativeBudgetStatus: View {
        let shares: NativeBudgetBarShares
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette

        var body: some View {
            if !hidden {
                content.font(.subheadline).foregroundStyle(Color.primary)
            }
        }

        @ViewBuilder private var content: some View {
            switch shares.status {
            case .within:
                if let remaining = shares.remaining {
                    Text(verbatim: NativeBudgetPaceText.left(remaining, locale: locale)).monospacedDigit()
                        .accessibilityLabel(
                            Text(verbatim: NativeBudgetPaceText.left(remaining, locale: locale, spoken: true)))
                }
            case .over:
                if let overBy = shares.overBy {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.circle")
                            .foregroundStyle(OverviewColors(palette: palette).negative).accessibilityHidden(true)
                        Text(verbatim: NativeBudgetPaceText.over(overBy, locale: locale)).monospacedDigit()
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: NativeBudgetPaceText.over(overBy, locale: locale, spoken: true)))
                }
            case .incomplete:
                Text.shell("Budget source inputs are incomplete.")
            case .unavailable:
                Text.shell("Unavailable")
            }
        }
    }

    struct NativeBudgetRowLabel: View {
        let name: String
        let shares: NativeBudgetBarShares
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                if textSize.isAccessibilitySize {
                    stacked
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(verbatim: name).fixedSize()
                            Spacer(minLength: 8)
                            NativeBudgetStatus(shares: shares).fixedSize()
                        }
                        stacked
                    }
                }
                NativeBudgetBar(shares: shares)
            }
            .accessibilityElement(children: .combine)
        }

        private var stacked: some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: name)
                NativeBudgetStatus(shares: shares)
            }
        }
    }
#endif
