import SwiftUI
import VeyrandiApplication
import VeyrandiUI
import WidgetKit

/// The header: the block symbol in the secondary label color, the name in Footnote semibold, and the space or a
/// total at the trailing edge.
struct SurfaceHeader: View {
    let block: SurfaceBlock
    let text: SystemSurfaceText
    /// The name of the object that the widget shows, such as the budget. Nil shows the block name.
    var title: String?
    let trailing: String?
    var trailingIsFigure = false
    var isSensitive = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Image(systemName: block.symbol).foregroundStyle(.secondary)
            Text(verbatim: title ?? block.name(text)).font(.footnote.weight(.semibold)).lineLimit(2)
            Spacer(minLength: 4)
            if let trailing {
                Text(verbatim: trailing)
                    .font(trailingIsFigure ? .footnote.weight(.bold) : .footnote)
                    .foregroundStyle(trailingIsFigure ? .primary : .secondary)
                    .lineLimit(1)
                    .privacySensitive(isSensitive && trailingIsFigure)
            }
        }
        .font(.footnote)
    }
}

/// A caption of facts. A separator never starts or ends a line: when the facts do not fit on one line, they move
/// to two lines at a fact boundary, and then the last facts drop.
struct SurfaceCaption: View {
    struct Updated: Hashable {
        /// "Updated 08:12".
        let word: String
        let time: String
    }

    let text: SystemSurfaceText
    let facts: [String]
    var updated: Updated?
    /// Small widgets show the clock symbol and the time in place of the word.
    var isCompact = false

    private var all: [String] { facts + (!isCompact ? updated.map { [$0.word] } ?? [] : []) }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            ViewThatFits(in: .horizontal) {
                line(all)
                if all.count > 1 {
                    let split = (all.count + 1) / 2
                    VStack(alignment: .leading, spacing: 0) {
                        line(Array(all.prefix(split)))
                        line(Array(all.dropFirst(split)))
                    }
                    // At larger text each part takes its own line before any part is left out.
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(all.enumerated()), id: \.offset) { line([$0.element]) }
                    }
                }
                line(Array(all.prefix(1)))
            }
            if isCompact, let updated {
                Label {
                    Text(verbatim: updated.time)
                } icon: {
                    Image(systemName: "clock.arrow.circlepath")
                }
                .labelStyle(.titleAndIcon)
                .lineLimit(1)
                .fixedSize()
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    private func line(_ parts: [String]) -> some View {
        Text(verbatim: text.facts(parts)).lineLimit(1)
    }
}

/// A secondary figure: a Caption 2 label over a Subheadline semibold value.
struct SurfaceFigurePair: View {
    let label: String
    let value: String?
    var isSensitive = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: label).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            if let value {
                Text(verbatim: value)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .privacySensitive(isSensitive)
            }
        }
    }
}

/// A list row: a glyph on a neutral circle, a name, a secondary line, and a trailing amount. No hairline.
struct SurfaceRow: View {
    let symbol: String
    /// A Lucide glyph from the app symbols, such as the stored glyph of a category. It replaces `symbol`.
    var asset: String?
    var glyphColor: Color = .secondary
    var isPlanned = false
    let name: String
    let detail: String?
    let amount: String?
    var isSensitive = false

    var body: some View {
        HStack(spacing: 8) {
            glyph
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: name).font(.footnote.weight(.medium)).lineLimit(1)
                if let detail {
                    Text(verbatim: detail).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            if let amount {
                Text(verbatim: amount)
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
                    .privacySensitive(isSensitive)
            }
        }
        .frame(minHeight: 34)
    }

    private var glyph: some View {
        ZStack {
            Circle().fill(.quaternary)
            if isPlanned { Circle().strokeBorder(glyphColor, lineWidth: 1.5) }
            Group {
                if let asset { Image(asset, bundle: SummaryChip.glyphBundle) } else { Image(systemName: symbol) }
            }
            .font(.caption2.weight(.semibold)).foregroundStyle(glyphColor)
        }
        .frame(width: 26, height: 26)
    }
}

/// A status line with its symbol, such as "Over €108".
struct SurfaceStatus: View {
    let symbol: String
    let text: String
    let color: Color
    var isSensitive = false

    var body: some View {
        Label {
            Text(verbatim: text).lineLimit(1)
        } icon: {
            Image(systemName: symbol).foregroundStyle(color)
        }
        .font(.caption.weight(.semibold))
        .privacySensitive(isSensitive)
    }
}

/// A bar of spent over limit. Over draws the full bar in the negative color. Hidden mode draws the track only.
struct SurfaceBar: View {
    /// Nil draws the empty track.
    let fraction: Double?
    var isOver = false
    var height: CGFloat = 6
    /// The even-pace share of the limit; a thin tick in the label color. Nil draws no tick.
    var paceShare: Double?
    @Environment(\.surfacePalette) private var palette

    var body: some View {
        Capsule()
            .fill(.quaternary)
            .overlay(alignment: .leading) {
                if let fraction {
                    GeometryReader { proxy in
                        Capsule()
                            .fill(
                                isOver
                                    ? AnyShapeStyle(SystemSurfaceColor.negative)
                                    : AnyShapeStyle(SystemSurfaceColor.chartInk(palette))
                            )
                            .frame(width: proxy.size.width * (isOver ? 1 : min(max(fraction, 0), 1)))
                    }
                    .widgetAccentable()
                }
            }
            .overlay(alignment: .leading) {
                if let paceShare, !isOver {
                    GeometryReader { proxy in
                        Rectangle().fill(.primary).frame(width: 1.5, height: height + 4)
                            .position(x: proxy.size.width * min(max(paceShare, 0), 1), y: proxy.size.height / 2)
                    }
                    .accessibilityHidden(true)
                }
            }
            .frame(height: height)
    }
}

/// The hero figure of a widget: the amount, its mask in hidden mode, or "Not available" when the value is missing.
struct SurfaceHero: View {
    let page: SurfacePage
    let amount: SystemSurfaceAmount?
    var signed = false

    var body: some View {
        if page.isHidden || amount != nil {
            SystemSurfaceFigure(
                page.isHidden ? nil : amount, currencyCode: page.currency, text: page.text, precision: page.precision,
                size: page.heroSize, signed: signed
            )
            .widgetAccentable()
            .privacySensitive(page.isSensitive)
        } else {
            Text(verbatim: page.text("Not available")).font(.title3.weight(.semibold)).foregroundStyle(.secondary)
        }
    }
}
