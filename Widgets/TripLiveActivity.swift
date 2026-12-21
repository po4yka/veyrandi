import SwiftUI
import VeyrandiApplication
import WidgetKit

struct TripLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TripActivityAttributes.self) { context in
            let model = TripActivityModel(context)
            HStack(spacing: 10) {
                TripCover(size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: model.title).font(VeyrandiTypography.allo(.body, weight: .medium))
                    Text(verbatim: model.dayOrStatus).font(VeyrandiTypography.allo(.subheadline))
                }
            }
            .padding(16)
            .accessibilityElement(children: .combine)
            .environment(\.surfacePalette, context.state.palette)
            .activityBackgroundTint(nil)
            .widgetURL(model.link.url)
        } dynamicIsland: { context in
            let model = TripActivityModel(context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    TripCover(size: 36).environment(\.surfacePalette, context.state.palette)
                }
                DynamicIslandExpandedRegion(.center) { Text(verbatim: model.title) }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(verbatim: model.dayOrStatus).font(VeyrandiTypography.allo(.footnote))
                }
            } compactLeading: {
                suitcase(model)
            } compactTrailing: {
                if model.isStale {
                    Image(systemName: "clock.arrow.circlepath")
                        .accessibilityLabel(Text(verbatim: model.dayOrStatus))
                } else {
                    Text(verbatim: model.dayShort).font(VeyrandiTypography.allo(.footnote, weight: .medium))
                }
            } minimal: {
                suitcase(model)
            }
            .widgetURL(model.link.url)
        }
    }

    private func suitcase(_ model: TripActivityModel) -> some View {
        Image(systemName: "suitcase.rolling.fill").accessibilityLabel(Text(verbatim: model.title))
    }
}

private struct TripActivityModel {
    let state: SystemSurfaceTripActivityContent
    let link: SystemSurfaceLink
    let isStale: Bool
    let text: SystemSurfaceText

    init(_ context: ActivityViewContext<TripActivityAttributes>) {
        let snapshot = SystemSurfaceSnapshotReader.read()
        state = context.state
        link = .trip(spaceID: context.attributes.spaceID, tripID: context.attributes.tripID)
        isStale = context.isStale
        text = SystemSurfaceText(localeIdentifier: snapshot?.localeIdentifier ?? Locale.current.identifier)
    }

    var title: String { text("Trip") }
    var dayOrStatus: String {
        isStale ? text("Update needed") : text("Day \(state.day) of \(state.dayCount)")
    }
    var dayShort: String { text("Day \(state.day)") }
}
