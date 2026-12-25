#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewTripsList: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeTripZoom) private var zoom
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var trips: [NativeOverviewTrip] = []
        @State private var isLoaded = false
        @State private var creating = false
        @State private var held = false

        private var today: FinancialDate? { ledger.financialDay(referenceDate) }

        var body: some View {
            LumenList {
                Section {
                    VStack(alignment: .leading, spacing: 20) {
                        year
                        Button {
                            creating = true
                        } label: {
                            Text.shell("New trip or event")
                        }
                        .buttonStyle(.actionCapsule).disabled(content?.value == nil)
                        .accessibilityIdentifier("native.overview.trip.new").nativeWriteControl()
                    }
                    .padding(.vertical, 4)
                }
                ForEach(trips.filter { !$0.isClosed }) { trip in
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .trip(tripID: trip.id))) {
                        NativeOverviewTripCard(trip: trip, today: today)
                    }
                    .buttonStyle(.lumenTripPress).navigationLinkIndicatorVisibility(.hidden)
                    .nativeTripZoomSource(trip.id, in: zoom).lumenOpenRows()
                }
                let closed = trips.filter(\.isClosed)
                if !closed.isEmpty {
                    Section {
                        ForEach(closed) { trip in
                            NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .trip(tripID: trip.id))) {
                                NativeClosedTripRow(trip: trip, today: today)
                            }
                        }
                    } header: {
                        Text.shell("Closed").foregroundStyle(Lumen.secondaryInk)
                    }
                }
            }
            .navigationTitle(Text.shell("Trips and events")).toolbarTitleDisplayMode(.inline)
            .onChange(of: content?.value?.trips, initial: true) { if !held { show() } }
            .onChange(of: creating) { if creating { held = true } }
            .sheet(isPresented: $creating, onDismiss: show) {
                NativeOverviewTripEditor(original: nil, now: ledger.now())
            }
        }

        @ViewBuilder private var year: some View {
            if content?.value != nil {
                if let today, let year = NativeTripYear(trips, today: today) { NativeTripYearLine(year: year) }
                if trips.isEmpty { Text.shell("No trips or events yet") }
            } else if content?.failed == true {
                Text.shell("Records could not be loaded. Your saved records are unchanged.")
                Button {
                    Task { await content?.load() }
                } label: {
                    Text.shell("Retry")
                }
                .buttonStyle(.actionCapsule)
            }
        }

        private func show() {
            held = false
            guard let next = content?.value?.trips else { return }
            defer { isLoaded = true }
            guard next != trips else { return }
            withAnimation(isLoaded ? Motion.settle(reduceMotion ? Motion.reduced : Motion.long) : nil) { trips = next }
        }
    }

    private struct NativeClosedTripRow: View {
        let trip: NativeOverviewTrip
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @Figures private var figures

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            NativeOverviewTripCostView(trip: trip) { projection, loading in
                layout {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: NativeNameMask.name(trip.definition.name, hidden: hidden))
                        Group {
                            NativeOverviewDateRange(period: trip.definition.dates)
                            if !hidden, !loading {
                                if projection?.spent == nil {
                                    Text.shell("Linked record costs are incomplete.")
                                } else if projection?.uncountedEventIDs.isEmpty == false {
                                    Text.shell("Records dated after today or excluded from reports are not counted.")
                                }
                            }
                        }
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if !hidden, let spent = projection?.spent {
                        let estimated = projection?.isEstimated == true || spent.quantization.wasRounded
                        OverviewAmount(
                            money: spent.money, estimated: estimated,
                            time: figures.trip(trip, projection, today: today, estimated: estimated)?.spent.text)
                    }
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    struct NativeTripsRootRow: View {
        let today: FinancialDate?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var trip: NativeOverviewTrip? {
            let open = (content?.value?.trips ?? []).filter { !$0.isClosed }
                .sorted { $0.definition.dates.start < $1.definition.dates.start }
            guard let today else { return open.first }
            return open.first { $0.definition.dates.contains(today) }
                ?? open.first { $0.definition.dates.start > today } ?? open.last
        }

        var body: some View {
            let phase = trip.map { NativeOverviewContextCover.phase($0.definition.dates, today: today) }
            NavigationLink(value: ledger.spaceID.overviewRoute(in: .analytics, .trips)) {
                NativeReportRow(title: Text.shell("Trips and events"), detail: detail(phase)) {
                    if case .inProgress(let day, let count) = phase, count > 0 {
                        NativeReportTimeMark(fraction: Double(day) / Double(count))
                    }
                }
            }
            .accessibilityIdentifier("native.analytics.trips")
        }

        private func detail(_ phase: SystemSurfaceDisplay.TripPhase?) -> Text? {
            guard let trip, let phase else { return nil }
            let localizer = Localizer(locale: locale)
            let state: String? =
                switch phase {
                case .upcoming(let days): localizer("\(days) days to start")
                case .inProgress(let day, let count): localizer("Day \(day) of \(count)")
                case .ended: localizer("Ended")
                }
            let name = NativeNameMask.name(trip.definition.name, hidden: hidden)
            return Text(verbatim: [name, state].compactMap(\.self).joined(separator: " · "))
        }
    }
#endif
