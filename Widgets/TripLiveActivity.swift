import SwiftUI
import VeyrandiApplication
import WidgetKit

/// The trip Live Activity. The host app projects the content for privacy before it submits it, so this view only
/// draws what the content holds.
struct TripLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TripActivityAttributes.self) { context in
            let model = TripActivityModel(context)
            TripActivityBanner(model: model)
                .privacySensitive(model.hasPrivateContent)
                .environment(\.surfacePalette, context.state.palette)
                .activityBackgroundTint(nil)
                .widgetURL(model.link.url)
        } dynamicIsland: { context in
            let model = TripActivityModel(context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    TripCover(size: 36).environment(\.surfacePalette, context.state.palette)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(verbatim: model.name).font(.headline).lineLimit(1).privacySensitive(model.hasPrivateContent)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(verbatim: model.dayOf).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    TripActivityFigure(model: model).privacySensitive(model.hasPrivateContent)
                        .environment(\.surfacePalette, context.state.palette)
                }
            } compactLeading: {
                Image(systemName: "suitcase.rolling.fill")
                    .accessibilityLabel(Text(verbatim: model.name))
                    .privacySensitive(model.hasPrivateContent)
            } compactTrailing: {
                Text(verbatim: model.dayShort).font(.caption.weight(.semibold))
                    .accessibilityLabel(Text(verbatim: model.text("\(model.name), \(model.dayShort)")))
                    .privacySensitive(model.hasPrivateContent)
            } minimal: {
                Image(systemName: "suitcase.rolling.fill")
                    .accessibilityLabel(Text(verbatim: model.name))
                    .privacySensitive(model.hasPrivateContent)
            }
            .widgetURL(model.link.url)
        }
    }
}

/// The strings of one Live Activity state, in the language of the latest snapshot.
struct TripActivityModel {
    let state: SystemSurfaceTripActivityContent
    let link: SystemSurfaceLink
    let isStale: Bool
    let text: SystemSurfaceText
    let currency: String
    let timeZoneID: String

    init(_ context: ActivityViewContext<TripActivityAttributes>) {
        let snapshot = SystemSurfaceSnapshotReader.read()
        state = SystemSurfaceTripActivity.display(
            context.state, snapshot: snapshot, spaceID: context.attributes.spaceID, tripID: context.attributes.tripID)
        link = .trip(spaceID: context.attributes.spaceID, tripID: context.attributes.tripID)
        isStale = context.isStale
        text = SystemSurfaceText(localeIdentifier: snapshot?.localeIdentifier ?? Locale.current.identifier)
        currency = context.state.currency
        timeZoneID = snapshot?.timeZoneID ?? TimeZone.current.identifier
    }

    var name: String { state.name ?? text("Trip") }
    var dayOf: String { text("Day \(state.day) of \(state.dayCount)") }
    var dayShort: String { text("Day \(state.day)") }
    var isShown: Bool { state.disclosure == .shown }
    var hasPrivateContent: Bool { state.disclosure != .generic }

    var caption: String {
        var parts: [String]
        switch state.disclosure {
        case .shown: parts = state.planned.map { [text("of \(text.money($0, precision: .exact)) planned")] } ?? []
        case .hidden: parts = [text("Amounts are hidden")]
        case .generic: parts = [text("Open to view")]
        }
        if isStale { parts.append(text("Updated \(text.time(state.updatedAt, timeZoneID: timeZoneID))")) }
        return text.facts(parts)
    }

    var fraction: Double? {
        guard isShown, let spent = state.spent?.plotted, let planned = state.planned?.plotted, planned > 0
        else { return nil }
        return spent / planned
    }

    var label: String {
        let figure: String
        switch state.disclosure {
        case .shown:
            let spent = state.spent.map { text.spoken($0) } ?? text("not available")
            figure = state.planned.map { text("\(spent) of \(text.spoken($0)) planned") } ?? spent
        case .hidden: figure = text("amounts hidden")
        case .generic: figure = text("open to view")
        }
        let label = text("\(name), Day \(state.day) of \(state.dayCount), \(figure)")
        guard isStale else { return label }
        return text.clauses([label, text("Updated \(text.time(state.updatedAt, timeZoneID: timeZoneID))")])
    }
}

/// The spent figure, its caption, and the spent-of-planned track.
struct TripActivityFigure: View {
    let model: TripActivityModel
    /// At accessibility text sizes the figure and the caption stay and the track drops (DESIGN.md section 16).
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if model.isShown, model.state.spent == nil {
                Text(verbatim: model.text("Not available")).font(.title3.weight(.semibold))
            } else {
                SystemSurfaceFigure(
                    model.isShown ? model.state.spent : nil, currencyCode: model.currency, text: model.text,
                    precision: .exact, size: 36)
            }
            Text(verbatim: model.caption).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            if !typeSize.isAccessibilitySize {
                SurfaceBar(fraction: model.fraction, isOver: (model.fraction ?? 0) > 1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: model.label))
    }
}

/// The Lock Screen banner: the cover, the name, the day of the trip, and the spent figure.
struct TripActivityBanner: View {
    let model: TripActivityModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                TripCover(size: 36)
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: model.name).font(.headline).lineLimit(1).privacySensitive(model.hasPrivateContent)
                    Text(verbatim: model.dayOf).font(.footnote).foregroundStyle(.secondary)
                }
            }
            TripActivityFigure(model: model)
        }
        .padding(16)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: model.label))
    }
}
