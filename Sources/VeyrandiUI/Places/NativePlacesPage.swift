#if os(iOS)
    import MapKit
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
                .navigationTitle(Text.shell("Places")).toolbarTitleDisplayMode(.inline)
                .navigationSubtitle(
                    session.report.map { OverviewPresentation.period($0.covered, locale: locale) } ?? ""
                )
                .toolbar { toolbar }
                .sheet(isPresented: $filtering) { NativePlacesFilterSheet(analytics: analytics, session: session) }
                .task(id: Key(input: analytics.input, filter: session.filter)) {
                    if !opened {
                        opened = true
                        session.reset()
                    }
                    await session.reload(analytics.input)
                }
                .animation(reduceMotion ? nil : Motion.settle(), value: session.selection)
        }

        @ViewBuilder private var content: some View {
            if let report, !session.showsList {
                NativePlacesMap(
                    report: report, access: monitor.access, session: session,
                    selected: session.selection.flatMap { id in report.places.first { $0.id == id } }
                )
                .accessibilityIdentifier("native.places")
            } else {
                Group {
                    if let report {
                        NativePlacesList(report: report, access: monitor.access, session: session)
                    } else if session.failed {
                        ContentUnavailableView {
                            Text.shell("The report could not be calculated. Check its source and period.")
                        }
                    } else {
                        ProgressView().lumenHold()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityIdentifier("native.places")
                .lumenPage()
            }
        }

        @ToolbarContentBuilder private var toolbar: some ToolbarContent {
            if !hidden {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        filtering = true
                    } label: {
                        Label {
                            if session.filter.isEmpty {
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

    struct NativePlacesMap: View {
        let report: NativePlacesReport
        let access: NativeLocationAccess
        @Bindable var session: NativePlacesSession
        let selected: NativePlaceRow?
        @Environment(\.horizontalSizeClass) private var sizeClass
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeRecordUndoBannerHeight) private var bannerHeight
        @ScaledMetric(relativeTo: .footnote) private var pinInset: CGFloat = 14
        @State private var position = MapCameraPosition.automatic
        @State private var cardHeight: CGFloat = 134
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
            .safeAreaPadding(.top, pinInset)
            .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
            .mapControls {
                if access.showsPosition { MapUserLocationButton() }
            }
            .safeAreaInset(edge: .bottom) { cardArea }
            .onGeometryChange(for: CGFloat.self) {
                $0.size.height
            } action: {
                mapHeight = $0
            }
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

        private var height: CGFloat {
            mapHeight > 0 ? min(cardHeight, mapHeight / 2) : cardHeight
        }

        private var cardArea: some View {
            HStack {
                if sizeClass == .regular { Spacer(minLength: 0) }
                ScrollView {
                    NativePlacesCard(report: report, access: access, place: selected, session: session)
                        .padding(16)
                        .onGeometryChange(for: CGFloat.self) {
                            $0.size.height
                        } action: {
                            cardHeight = $0
                        }
                }
                .frame(height: height)
                .frame(maxWidth: sizeClass == .regular ? 360 : .infinity)
                .lumenFloating(cornerRadius: 20)
            }
            .padding(.horizontal, 12).padding(.bottom, 8 + bannerHeight)
        }

    }

    struct NativePlacePin: View {
        let place: NativePlaceRow
        let selected: Bool
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            VStack(spacing: 2) {
                NativeEntityMark(identity: place.category?.identity ?? .uncategorized, form: .disc, discSize: 32)
                    .overlay { if selected { Circle().stroke(Color.primary, lineWidth: 2) } }
                    .scaleEffect(selected ? 1.15 : 1)
                if !hidden, let total = amount {
                    Text(verbatim: total)
                        .font(Font.allo(.footnote, weight: .medium)).monospacedDigit().lineLimit(1)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .foregroundStyle(selected ? Color(uiColor: .systemBackground) : .primary)
                        .background(selected ? AnyShapeStyle(.primary) : AnyShapeStyle(.clear), in: .capsule)
                        .lumenFloating(in: .capsule)
                }
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                Text(verbatim: NativePlacesText.spoken(place, hidden: hidden, time: time?.spoken, locale: locale))
            )
            .accessibilityIdentifier("native.places.pin.\(place.id.rawValue.uuidString)")
        }

        private var time: (shown: String, spoken: String)? {
            figures.spending(place.life, money: place.total, estimated: place.isEstimated)
        }

        private var amount: String? {
            time?.shown
                ?? OverviewPresentation.money(place.total).map {
                    NativeAnalyticsText.amount($0, estimated: place.isEstimated, locale: locale)
                }
        }
    }

    enum NativePlacesText {
        static func spoken(_ place: NativePlaceRow, hidden: Bool, time: String?, locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            let total: String? =
                hidden
                ? nil
                : time
                    ?? OverviewPresentation.money(place.total).map {
                        NativeAnalyticsText.amount($0, estimated: place.isEstimated, locale: locale)
                    }
            return [
                place.name, place.address, place.category?.name, total,
                localizer("\(place.recordCount) records"),
            ].compactMap { $0 }.joined(separator: ", ")
        }

        static func day(_ date: FinancialDate, locale: Locale) -> String {
            NativeFinancialDay.display(date)?.formatted(
                Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale, calendar: locale.calendar))
                ?? Localizer(locale: locale)("Unavailable")
        }
    }
#endif
