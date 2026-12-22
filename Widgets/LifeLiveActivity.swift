import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

struct LifeLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LifeActivityAttributes.self) { context in
            let model = LifeActivityModel(context)
            HStack(spacing: 12) {
                Image(systemName: model.symbol).font(VeyrandiTypography.allo(.body)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: model.title).font(VeyrandiTypography.allo(.body, weight: .medium))
                    Text(verbatim: model.detail).font(VeyrandiTypography.allo(.subheadline))
                }
            }
            .padding(16)
            .accessibilityElement(children: .combine)
            .activityBackgroundTint(nil)
            .widgetURL(model.link.url)
        } dynamicIsland: { context in
            let model = LifeActivityModel(context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { icon(model) }
                DynamicIslandExpandedRegion(.center) { Text(verbatim: model.title) }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(verbatim: model.detail).font(VeyrandiTypography.allo(.footnote))
                }
            } compactLeading: {
                icon(model)
            } compactTrailing: {
                Text(verbatim: model.short).font(VeyrandiTypography.allo(.footnote, weight: .medium))
            } minimal: {
                icon(model)
            }
            .widgetURL(model.link.url)
        }
    }

    private func icon(_ model: LifeActivityModel) -> some View {
        Image(systemName: model.symbol).accessibilityLabel(Text(verbatim: model.title))
    }
}

private struct LifeActivityModel {
    let state: SystemSurfaceLifeActivityContent
    let link: SystemSurfaceLink
    let isStale: Bool
    let text: SystemSurfaceText

    init(_ context: ActivityViewContext<LifeActivityAttributes>) {
        let snapshot = SystemSurfaceSnapshotReader.read()
        state = context.state
        isStale = context.isStale
        text = SystemSurfaceText(
            localeIdentifier: snapshot?.localeIdentifier ?? Bundle.main.preferredLocalizations.first ?? "en")
        link =
            switch context.attributes.kind {
            case .shopping: .shoppingList(spaceID: context.attributes.spaceID, listID: context.attributes.itemID)
            case .weekend: .weekendWindow(spaceID: context.attributes.spaceID, windowID: context.attributes.itemID)
            }
    }

    var symbol: String { state.kind == .shopping ? "cart.fill" : "calendar" }
    var title: String { state.kind == .shopping ? text("Shopping list") : text("Weekend budget") }

    var detail: String {
        if isStale { return text("Update needed") }
        guard state.kind == .shopping else { return state.dates.map { text.range($0) } ?? "" }
        return text("\(state.checked) of \(state.itemCount) checked")
    }

    var short: String {
        if state.kind == .shopping { return "\(state.checked)/\(state.itemCount)" }
        return state.dates.map { text.dayMonth($0.end) } ?? ""
    }
}
