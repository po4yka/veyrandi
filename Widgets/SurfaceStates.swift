import SwiftUI
import WidgetKit

/// A ready widget with nothing to show for its block, such as no budget or nothing planned.
struct SurfaceEmpty: View {
    let page: SurfacePage
    let block: SurfaceBlock
    let title: String
    var caption: String?
    var label: String?

    var body: some View {
        Group {
            switch page.family {
            case .accessoryInline:
                Label {
                    Text(verbatim: title)
                } icon: {
                    Image(systemName: block.symbol)
                }
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    Image(systemName: block.symbol).font(.title3)
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Label {
                        Text(verbatim: block.name(page.text))
                    } icon: {
                        Image(systemName: block.symbol)
                    }
                    .font(.headline)
                    Text(verbatim: title)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                system
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: page.spoken(label ?? page.text("\(block.name(page.text)), \(title)"))))
    }

    private var system: some View {
        VStack(alignment: .leading, spacing: 4) {
            SurfaceHeader(
                block: block, text: page.text,
                trailing: page.isGeneric ? nil : (page.family == .systemSmall ? page.spaceInitial : page.space))
            Spacer(minLength: 4)
            Text(verbatim: title).font(.title3.weight(.semibold)).lineLimit(2)
            if let caption {
                SurfaceCaption(
                    text: page.text, facts: [caption], updated: page.updated, isCompact: page.family == .systemSmall)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// The generic StandBy layout: days, counts, or dates only, with "Open to view".
struct SurfaceGenericSmall: View {
    let page: SurfacePage
    let block: SurfaceBlock
    /// The big line, such as "As of 24 Sep" or "6 days left".
    let title: String
    var period: String?
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            SurfaceHeader(block: block, text: page.text, trailing: nil)
            Spacer(minLength: 4)
            Text(verbatim: title).font(.title2.weight(.bold)).lineLimit(2).minimumScaleFactor(0.8)
            SurfaceCaption(
                text: page.text, facts: (period.map { [$0] } ?? []) + [page.text("Open to view")],
                updated: page.updated, isCompact: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: page.spoken(label)))
    }
}
