#if os(iOS)
    import MapKit
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Places report: the expense of the Analytics scope on a map, with a list that holds the same content.
    struct NativePlacesPage: View {
        let analytics: NativeAnalyticsSession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var opened = false
        @State private var monitor = NativeLocationAccessMonitor()
        @State private var filtering = false

        private struct Key: Hashable {
            let input: NativeAnalyticsInput?
            let filter: NativeAnalyticsFilter
        }

        private var session: NativePlacesSession { analytics.places }

        private var report: NativePlacesReport? {
            hidden ? session.report?.hidingPlaces(named: Localizer(locale: locale)("Place")) : session.report
        }

        var body: some View {
            content
                .accessibilityIdentifier("native.places")
                .navigationTitle(Text.shell("Places")).toolbarTitleDisplayMode(.inline)
                .navigationSubtitle(
                    session.report.map { OverviewPresentation.period($0.covered, locale: locale) } ?? ""
                )
                .toolbar { toolbar }
                .sheet(isPresented: $filtering) { NativePlacesFilterSheet(analytics: analytics, session: session) }
                .task(id: Key(input: analytics.input, filter: session.filter)) {
                    // The account and category filters reset when the page opens, not on the way back from its records.
                    if !opened {
                        opened = true
                        session.reset()
                    }
                    await session.reload(analytics.input)
                }
                .animation(reduceMotion ? nil : Motion.settle(), value: session.selection)
        }

        @ViewBuilder private var content: some View {
            if let report {
                if session.showsList {
                    NativePlacesList(
                        report: report, access: monitor.access, session: session, analytics: analytics)
                } else {
                    NativePlacesMap(
                        report: report, access: monitor.access, session: session,
                        selected: session.selection.flatMap { id in report.places.first { $0.id == id } })
                }
            } else if session.failed {
                ContentUnavailableView {
                    Text.shell("The report could not be calculated. Check its source and period.")
                }
            } else {
                ProgressView()
            }
        }

        @ToolbarContentBuilder private var toolbar: some ToolbarContent {
            // The filter choices name accounts and categories with expense.
            if !hidden {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        filtering = true
                    } label: {
                        Label {
                            // swiftlint:disable:next empty_count
                            if session.filter.count == 0 {
                                Text.shell("Filters")
                            } else {
                                Text.shell("Filters: \(session.filter.count)")
                            }
                        } icon: {
                            Image(systemName: "line.3.horizontal.decrease")
                        }
                    }
                    .accessibilityIdentifier("native.places.filters")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    session.showsList.toggle()
                } label: {
                    Label {
                        session.showsList ? Text.shell("Show map") : Text.shell("Show list")
                    } icon: {
                        Image(systemName: session.showsList ? "map" : "list.bullet")
                    }
                }
                .accessibilityIdentifier("native.places.toggle")
            }
        }
    }

    /// The map. Pins carry the place identity, so a re-sort after an edit keeps the selection. The card is an inset,
    /// so MapKit keeps pins and the attribution above it.
    struct NativePlacesMap: View {
        let report: NativePlacesReport
        let access: NativeLocationAccess
        @Bindable var session: NativePlacesSession
        let selected: NativePlaceRow?
        @Environment(\.horizontalSizeClass) private var sizeClass
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var position = MapCameraPosition.automatic
        @State private var cardHeight: CGFloat = 0
        @State private var mapHeight: CGFloat = 0

        var body: some View {
            Map(position: $position, selection: $session.selection) {
                ForEach(report.places) { place in
                    Annotation(place.name, coordinate: coordinate(place), anchor: .bottom) {
                        NativePlacePin(place: place, selected: place.id == session.selection)
                    }
                    .tag(place.id)
                    .annotationTitles(.hidden)
                }
                if access.showsPosition { UserAnnotation() }
            }
            .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
            .mapControls {
                if access.showsPosition { MapUserLocationButton() }
            }
            .onGeometryChange(for: CGFloat.self) {
                $0.size.height
            } action: {
                mapHeight = $0
            }
            .safeAreaInset(edge: .bottom) { cardArea }
            .background {
                Button {
                    session.selection = nil
                } label: {
                    Text(verbatim: "")
                }
                .keyboardShortcut(.cancelAction).disabled(session.selection == nil).hidden()
            }
        }

        private func coordinate(_ place: NativePlaceRow) -> CLLocationCoordinate2D {
            .init(latitude: place.location.latitude, longitude: place.location.longitude)
        }

        /// One height for the summary and every place: the tallest of them, at most a third of the map. Selecting a
        /// place then moves no pin, and taller content scrolls in the card.
        private var height: CGFloat {
            mapHeight > 0 ? min(cardHeight, mapHeight / 3) : cardHeight
        }

        private var cardArea: some View {
            HStack {
                if sizeClass == .regular { Spacer(minLength: 0) }
                ScrollView {
                    NativePlacesCard(report: report, access: access, place: selected, session: session)
                        .padding(16)
                }
                .frame(height: height)
                .frame(maxWidth: sizeClass == .regular ? 360 : .infinity)
                .background(.regularMaterial, in: .rect(cornerRadius: 20))
                .background(alignment: .top) { measure }
            }
            .padding(.horizontal, 12).padding(.bottom, 8)
        }

        /// The hidden states set the height. They are not in the accessibility tree.
        private var measure: some View {
            ZStack(alignment: .top) {
                NativePlacesCard(report: report, access: access, place: nil, session: session).padding(16)
                ForEach(report.places) { place in
                    NativePlacesCard(report: report, access: access, place: place, session: session).padding(16)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .hidden()
            .accessibilityHidden(true)
            .allowsHitTesting(false)
            .onGeometryChange(for: CGFloat.self) {
                $0.size.height
            } action: {
                cardHeight = $0
            }
        }
    }

    /// The category glyph on the color of its largest category, with the amount under it. Hidden amounts remove the
    /// amount, also from the spoken label. A selected pin scales and gets a ring in the label color.
    struct NativePlacePin: View {
        let place: NativePlaceRow
        let selected: Bool
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            VStack(spacing: 2) {
                Image("tag", bundle: .module)
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(OverviewColors.category(place.category?.color), in: .circle)
                    .overlay { if selected { Circle().stroke(Color.primary, lineWidth: 2) } }
                    .scaleEffect(selected ? 1.15 : 1)
                if !hidden, let total = amount {
                    Text(verbatim: total)
                        .font(.caption2.weight(.semibold)).monospacedDigit().lineLimit(1)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .foregroundStyle(selected ? Color(uiColor: .systemBackground) : .primary)
                        .background(selected ? AnyShapeStyle(.primary) : AnyShapeStyle(.regularMaterial), in: .capsule)
                }
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: NativePlacesText.spoken(place, hidden: hidden, locale: locale)))
            .accessibilityIdentifier("native.places.pin.\(place.id.rawValue.uuidString)")
        }

        private var amount: String? {
            OverviewPresentation.money(place.total).map {
                NativeAnalyticsText.amount($0, estimated: place.isEstimated, locale: locale)
            }
        }
    }

    enum NativePlacesText {
        /// Names the place, its address, its category, its total and its record count, so two places with one name are
        /// told apart. Hidden amounts leave out the total.
        static func spoken(_ place: NativePlaceRow, hidden: Bool, locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            let total: String? =
                hidden
                ? nil
                : OverviewPresentation.money(place.total).map {
                    NativeAnalyticsText.amount($0, estimated: place.isEstimated, locale: locale)
                }
            return [
                place.name, place.address, place.category?.name, total,
                localizer("\(place.recordCount) records"),
            ].compactMap { $0 }.joined(separator: ", ")
        }

        static func day(_ date: FinancialDate, locale: Locale) -> String {
            NativeFinancialDay.display(date)?.formatted(
                Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }
    }
#endif
