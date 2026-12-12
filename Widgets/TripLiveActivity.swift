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
                    Text(verbatim: model.title).font(.headline)
                    Text(verbatim: model.dayOf).font(.subheadline)
                    if model.isStale {
                        Text(verbatim: model.updated).font(.caption).foregroundStyle(.secondary)
                    }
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
                DynamicIslandExpandedRegion(.trailing) { Text(verbatim: model.dayOf).font(.footnote) }
                DynamicIslandExpandedRegion(.bottom) {
                    if model.isStale { Text(verbatim: model.updated).font(.caption) }
                }
            } compactLeading: {
                suitcase(model)
            } compactTrailing: {
                Text(verbatim: model.dayShort).font(.caption.weight(.semibold))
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
    let timeZoneID: String

    init(_ context: ActivityViewContext<TripActivityAttributes>) {
        let snapshot = SystemSurfaceSnapshotReader.read()
        state = context.state
        link = .trip(spaceID: context.attributes.spaceID, tripID: context.attributes.tripID)
        isStale = context.isStale
        text = SystemSurfaceText(localeIdentifier: snapshot?.localeIdentifier ?? Locale.current.identifier)
        timeZoneID = snapshot?.timeZoneID ?? TimeZone.current.identifier
    }

    var title: String { text("Trip") }
    var dayOf: String { text("Day \(state.day) of \(state.dayCount)") }
    var dayShort: String { text("Day \(state.day)") }

    var updated: String { text("Updated \(text.time(state.updatedAt, timeZoneID: timeZoneID))") }
}
