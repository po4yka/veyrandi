import SwiftUI
import VeyrandiApplication
import WidgetKit

struct TripWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "dev.po4yka.veyrandi.trip", intent: TripWidgetIntent.self, provider: SurfaceProvider()
        ) { entry in
            SurfaceWidgetView(block: .trip, entry: entry) { TripView(page: $0) }
        }
        .configurationDisplayName(Text(verbatim: SystemSurfaceText.current("Trip")))
        .description(Text(verbatim: SystemSurfaceText.current("Days to your next trip.")))
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct TripCover: View {
    let size: CGFloat
    @Environment(\.surfacePalette) private var palette

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
            .fill(SystemSurfaceColor.coverDeep(palette))
            .overlay {
                Image(systemName: "suitcase.rolling.fill").font(.system(size: size * 0.45)).foregroundStyle(.white)
            }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct TripView: View {
    let page: SurfacePage

    private var text: SystemSurfaceText { page.text }
    private var name: String { SurfaceBlock.trip.name(text) }

    var body: some View {
        Group {
            if let trip = page.content.trip {
                layout(trip)
            } else {
                SurfaceEmpty(page: page, block: .trip, title: text("No trip planned"))
            }
        }
        .widgetURL(SurfaceBlock.trip.link(page.content).url)
    }

    private func days(_ trip: SystemSurfaceTrip) -> String {
        switch SystemSurfaceDisplay.tripPhase(trip.dates, on: page.day) {
        case .upcoming(let count): text("\(count) days to start")
        case .inProgress(let day, let count): text("Day \(day) of \(count)")
        case .ended: text("Trip ended")
        }
    }

    private func layout(_ trip: SystemSurfaceTrip) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if page.family == .systemSmall {
                HStack(alignment: .top) {
                    TripCover(size: 40)
                    Spacer()
                    Text(verbatim: page.spaceInitial).font(VeyrandiTypography.allo(.footnote)).foregroundStyle(
                        .secondary)
                }
                Spacer(minLength: 0)
                hero(trip)
                Text(verbatim: trip.name).font(VeyrandiTypography.allo(.footnote, weight: .medium)).lineLimit(1)
                SurfaceCaption(text: text, facts: [text.range(trip.dates)], updated: page.updated, isCompact: true)
            } else {
                SurfaceHeader(block: .trip, text: text, trailing: page.space)
                Spacer(minLength: 0)
                HStack(spacing: 10) {
                    TripCover(size: 44)
                    VStack(alignment: .leading, spacing: 0) {
                        hero(trip)
                        Text(verbatim: text("\(trip.name) · \(text.range(trip.dates))"))
                            .font(VeyrandiTypography.allo(.footnote, weight: .medium))
                            .lineLimit(1)
                    }
                }
                planned(trip)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: page.spoken(label(trip))))
    }

    private func hero(_ trip: SystemSurfaceTrip) -> some View {
        let size: CGFloat = page.family == .systemSmall ? 34 : 36
        var phrase = AttributedString()
        var run = ""
        var runIsDigit = false
        func flush() {
            guard !run.isEmpty else { return }
            var piece = AttributedString(run)
            piece.font = SystemSurfaceFigure.font(
                face: runIsDigit ? "Allo-Bold" : "Allo-Medium", size: runIsDigit ? size : size * 0.58)
            if !runIsDigit { piece.foregroundColor = .secondary }
            phrase += piece
            run = ""
        }
        for character in days(trip) {
            if character.isNumber != runIsDigit { flush() }
            runIsDigit = character.isNumber
            run.append(character)
        }
        flush()
        return Text(phrase)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .widgetAccentable()
    }

    @ViewBuilder private func planned(_ trip: SystemSurfaceTrip) -> some View {
        let value = page.isHidden ? nil : trip.planned.map { text.money($0, precision: .exact) }
        SurfaceCaption(text: text, facts: [text("Planned")] + (value.map { [$0] } ?? []), updated: page.updated)
            .privacySensitive(page.isSensitive)
        if let fraction = spentFraction(trip) {
            HStack(spacing: 6) {
                Text(verbatim: text("Spent of planned")).font(VeyrandiTypography.allo(.footnote)).foregroundStyle(
                    .secondary)
                SurfaceBar(fraction: fraction, isOver: fraction > 1).frame(width: 120)
            }
            .privacySensitive(page.isSensitive)
        }
    }

    private func spentFraction(_ trip: SystemSurfaceTrip) -> Double? {
        guard !page.isHidden, let spent = trip.spent?.plotted, let planned = trip.planned?.plotted,
            spent > 0, planned > 0
        else { return nil }
        return spent / planned
    }

    private func label(_ trip: SystemSurfaceTrip) -> String {
        let range = text.range(trip.dates)
        let head = text("\(name), \(page.space): \(trip.name), \(days(trip)), \(range)")
        guard page.family == .systemMedium, !page.isHidden, let planned = trip.planned else {
            return page.isHidden ? text.clauses([head, text("amounts hidden")]) : head
        }
        return text.clauses([head, text("\(text.spoken(planned)) planned")])
    }
}
