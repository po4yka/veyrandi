import SwiftUI
import WidgetKit

struct SurfaceEmpty: View {
    let page: SurfacePage
    let block: SurfaceBlock
    let title: String
    var caption: String?
    var label: String?

    var body: some View {
        Group {
            switch page.family {
            #if os(iOS)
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
                        .font(VeyrandiTypography.allo(.body, weight: .medium))
                        Text(verbatim: title)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
            #endif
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
                trailing: page.family == .systemSmall ? page.spaceInitial : page.space)
            Spacer(minLength: 4)
            Text(verbatim: title).font(VeyrandiTypography.allo(.body, weight: .medium)).lineLimit(2)
            if let caption {
                SurfaceCaption(
                    text: page.text, facts: [caption], updated: page.updated, isCompact: page.family == .systemSmall)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
