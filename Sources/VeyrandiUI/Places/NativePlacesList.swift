#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlacesList: View {
        let report: NativePlacesReport
        let access: NativeLocationAccess
        let session: NativePlacesSession
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            List {
                Group {
                    Section { NativePlacesSummary(report: report, access: access, session: session) }
                    if !report.places.isEmpty {
                        let ranked = Self.ranked(report.places, figures: figures)
                        Section {
                            ForEach(ranked.places) { place in
                                Button {
                                    session.selection = place.id
                                    session.showsList = false
                                } label: {
                                    row(place, time: ranked.times?[place.id])
                                }
                                .foregroundStyle(.primary)
                                .accessibilityIdentifier("native.places.row.\(place.id.rawValue.uuidString)")
                            }
                        }
                    }
                }
                .lumenListRows()
            }
            .accessibilityIdentifier("native.places.list")
        }

        static func ranked(
            _ places: [NativePlaceRow], figures: FigureRenderer
        ) -> (places: [NativePlaceRow], times: [NativePlaceRow.ID: (shown: String, spoken: String)]?) {
            guard let times = figures.spending(places.map { ($0.life, $0.total, $0.isEstimated) }) else {
                return (places, nil)
            }
            let order: [Int]
            do {
                order = try FigureRenderer.order(times)
            } catch {
                NativeFailureLog.record("places time order", error)
                return (places, nil)
            }
            return (
                order.map { places[$0] },
                Dictionary(zip(places.map(\.id), times.map(\.text))) { first, _ in first }
            )
        }

        private func row(_ place: NativePlaceRow, time: (shown: String, spoken: String)?) -> some View {
            LabeledContent {
                OverviewAmount(
                    money: OverviewPresentation.money(place.total), estimated: place.isEstimated, time: time)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: place.name)
                    if let address = place.address {
                        Text(verbatim: address).font(Font.allo(.footnote)).foregroundStyle(
                            OverviewColors.secondaryLabel)
                    }
                    HStack(spacing: 0) {
                        Text.shell("\(place.recordCount) records")
                        Text(verbatim: " · " + NativePlacesText.day(place.latestRecord, locale: locale))
                    }
                    .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }
    }

    struct NativePlacesNotOnMapPage: View {
        let report: NativePlacesReport
        @Figures private var figures

        var body: some View {
            LumenList {
                if !report.noPlace.isEmpty {
                    section(
                        report.noPlace, source: .noPlace, id: "noPlace",
                        title: Text.shell("No place"),
                        hint: Text.shell("Add a place in the Location field of a record."))
                }
                if !report.noMapPosition.isEmpty {
                    section(
                        report.noMapPosition, source: .noMapPosition, id: "noMapPosition",
                        title: Text.shell("No map position"),
                        hint: Text.shell("Search for the place to keep its position."))
                }
            }
            .accessibilityIdentifier("native.places.notOnMapPage")
            .navigationTitle(Text.shell("Not on the map")).toolbarTitleDisplayMode(.inline)
        }

        private func section(
            _ value: NativePlacesUnmapped, source: PlacesRecordSource, id: String, title: Text, hint: Text
        ) -> some View {
            Section {
                NavigationLink(value: ShellRoute.analytics(.placesRecords(source))) {
                    LabeledContent {
                        OverviewAmount(
                            money: OverviewPresentation.money(value.total), estimated: value.isEstimated,
                            time: figures.spending(value.life, money: value.total, estimated: value.isEstimated))
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            title
                            Text.shell("\(value.count) records")
                                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                        }
                    }
                }
                .accessibilityIdentifier("native.places.notOnMap.\(id)")
            } footer: {
                hint.foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    struct NativePlacesFilterSheet: View {
        let analytics: NativeAnalyticsSession
        @Bindable var session: NativePlacesSession
        @Environment(\.dismiss) private var dismiss

        private var range: Binding<NativeAnalyticsRange> {
            analytics.rangeSelection
        }

        var body: some View {
            NavigationStack {
                form
                    .navigationTitle(Text.shell("Filters")).toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Done")
                            }
                        }
                    }
            }
            .presentationDetents([.medium, .large])
        }

        private var form: some View {
            LumenForm {
                Section {
                    Picker(selection: range) {
                        Text.shell("Week").tag(NativeAnalyticsRange.week)
                        Text.shell("Month").tag(NativeAnalyticsRange.month)
                        Text.shell("Year").tag(NativeAnalyticsRange.year)
                    } label: {
                        Text.shell("Period")
                    }
                    .pickerStyle(.segmented)
                    if let scope = analytics.input?.scope {
                        HStack {
                            step(scope, by: -1)
                            Spacer()
                            step(scope, by: 1)
                        }
                        .buttonStyle(.borderless)
                    }
                }
                if let report = session.report {
                    Section {
                        Picker(selection: $session.filter.account) {
                            Text.shell("All accounts").tag(EntityID<Account>?.none)
                            ForEach(report.filterAccounts) { option in
                                Text(verbatim: option.name).tag(EntityID<Account>?.some(option.id))
                            }
                        } label: {
                            Text.shell("Account")
                        }
                        .accessibilityIdentifier("native.places.filter.accountPicker")
                        Picker(selection: $session.filter.category) {
                            Text.shell("All categories").tag(EntityID<VeyrandiCore.Category>?.none)
                            ForEach(report.filterCategories) { option in
                                Text(verbatim: option.name).tag(EntityID<VeyrandiCore.Category>?.some(option.id))
                            }
                        } label: {
                            Text.shell("Category")
                        }
                        .accessibilityIdentifier("native.places.filter.categoryPicker")
                    }
                }
            }
        }

        private func step(_ scope: NativeAnalyticsScope, by delta: Int) -> some View {
            Button {
                do {
                    analytics.select(anchor: try scope.stepped(by: delta).period.start)
                } catch {
                    return
                }
            } label: {
                delta < 0 ? Text.shell("Previous period") : Text.shell("Next period")
            }
        }
    }

    struct NativePlacesRootRow: View {
        let session: NativeAnalyticsSession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        var body: some View {
            NavigationLink(value: ShellRoute.analytics(.places)) {
                NativeReportRow(title: Text.shell("Places"), detail: session.placesSummary.map(detail)) {
                    if !hidden, let shares, !shares.isEmpty { NativeReportPlacesMark(shares: shares) }
                }
            }
            .accessibilityIdentifier("native.analytics.report.places")
        }

        private var shares: [Double]? {
            guard let places = session.placesSummary?.places else { return nil }
            let totals = places.compactMap { OverviewChartGeometry.value($0.total) }.filter { $0 > 0 }
                .sorted(by: >).prefix(3)
            return totals.first.map { largest in totals.map { $0 / largest } }
        }

        private func detail(_ report: NativePlacesReport) -> Text {
            let period = OverviewPresentation.period(report.covered, locale: locale)
            if report.places.isEmpty { return Text.shell("\(period) · No records with a place") }
            guard !hidden, let money = OverviewPresentation.money(report.total) else {
                return Text.shell("\(period) · \(report.places.count) places")
            }
            let amount =
                figures.spending(report.life, money: report.total, estimated: report.isEstimated)?.shown
                ?? NativeAnalyticsText.amount(money, estimated: report.isEstimated, locale: locale)
            return Text.shell("\(period) · \(amount) spent at \(report.places.count) places")
        }
    }
#endif
