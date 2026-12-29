import SwiftUI
import VeyrandiApplication
import WidgetKit

struct SurfaceHeader: View {
    let block: SurfaceBlock
    let text: SystemSurfaceText
    var title: String?
    let trailing: String?
    var trailingIsFigure = false
    var isSensitive = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            block.image.foregroundStyle(.secondary)
            Text(verbatim: title ?? block.name(text)).font(VeyrandiTypography.allo(.footnote, weight: .medium))
                .lineLimit(2)
            Spacer(minLength: 4)
            if let trailing {
                Text(verbatim: trailing)
                    .font(VeyrandiTypography.allo(.footnote, weight: trailingIsFigure ? .medium : .regular))
                    .foregroundStyle(trailingIsFigure ? .primary : .secondary)
                    .lineLimit(1)
                    .privacySensitive(isSensitive && trailingIsFigure)
            }
        }
        .font(VeyrandiTypography.allo(.footnote))
    }
}

struct SurfaceCaption: View {
    struct Updated: Hashable {
        let word: String
        let time: String
    }

    let text: SystemSurfaceText
    let facts: [String]
    var updated: Updated?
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
        .font(VeyrandiTypography.allo(.footnote))
        .foregroundStyle(.secondary)
    }

    private func line(_ parts: [String]) -> some View {
        Text(verbatim: text.facts(parts)).lineLimit(1)
    }
}

struct SurfaceFigurePair: View {
    let label: String
    let value: String?
    var isSensitive = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: label).font(VeyrandiTypography.allo(.footnote)).foregroundStyle(.secondary).lineLimit(1)
            if let value {
                Text(verbatim: value)
                    .font(VeyrandiTypography.allo(.subheadline, weight: .medium))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .privacySensitive(isSensitive)
            }
        }
    }
}

struct SurfaceRow: View {
    @ScaledMetric(relativeTo: .footnote) private var scale: CGFloat = 1
    let symbol: String
    var asset: String?
    var service: NativeServiceBrand?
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
                Text(verbatim: name).font(VeyrandiTypography.allo(.footnote, weight: .medium)).lineLimit(1)
                if let detail {
                    Text(verbatim: detail).font(VeyrandiTypography.allo(.footnote)).foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            if let amount {
                Text(verbatim: amount)
                    .font(VeyrandiTypography.allo(.footnote, weight: .medium))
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
                if let service {
                    NativeServiceGlyph(service: service, size: 15 * min(scale, 1.3), isGlass: false)
                } else if let asset {
                    Image(asset, bundle: Bundle.presentation)
                } else {
                    Image(systemName: symbol)
                }
            }
            .font(VeyrandiTypography.allo(.footnote, weight: .medium)).foregroundStyle(glyphColor)
        }
        .frame(width: 26, height: 26)
    }
}

struct SurfaceFittedRows<Content: View>: View {
    let page: SurfacePage
    let limit: Int
    @ViewBuilder let content: (Int) -> Content

    var body: some View {
        if page.typeSize <= .large {
            content(limit)
        } else {
            ViewThatFits(in: .vertical) {
                ForEach((1...limit).reversed(), id: \.self) { content($0) }
            }
        }
    }
}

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
        .font(VeyrandiTypography.allo(.footnote, weight: .medium))
        .privacySensitive(isSensitive)
    }
}

struct SurfaceBar: View {
    let fraction: Double?
    var isOver = false
    var height: CGFloat = 6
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
                                    : AnyShapeStyle(SystemSurfaceColor.mark(palette))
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
            Text(verbatim: page.text("Not available")).font(VeyrandiTypography.allo(.body, weight: .medium))
                .foregroundStyle(
                    .secondary)
        }
    }
}
