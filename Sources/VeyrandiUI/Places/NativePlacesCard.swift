#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlacesCard: View {
        let report: NativePlacesReport
        let access: NativeLocationAccess
        let place: NativePlaceRow?
        let session: NativePlacesSession
        @Environment(\.locale) private var locale
        @Figures private var renderer
        @AccessibilityFocusState private var nameFocused: Bool

        var body: some View {
            Group {
                if let place {
                    selected(place)
                } else {
                    NativePlacesSummary(report: report, access: access, session: session)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private func selected(_ place: NativePlaceRow) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: place.name).font(Font.allo(.body, weight: .medium))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($nameFocused)
                    .accessibilityIdentifier("native.places.card.name")
                if let address = place.address {
                    Text(verbatim: address).font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                }
                if let category = place.category {
                    Group {
                        if place.hasOtherCategories {
                            Text.shell("Mostly \(category.name)")
                        } else {
                            Text(verbatim: category.name)
                        }
                    }
                    .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 16) { figures(place) }.fixedSize()
                    VStack(alignment: .leading, spacing: 8) { figures(place) }
                }
                Text(
                    verbatim: NativeAnalyticsText.caption(
                        status: report.status, covered: report.covered, locale: locale)
                )
                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                if place.isEstimated { NativePlacesConversionNote() }
                NavigationLink(value: ShellRoute.analytics(.placesRecords(.place(place.id.rawValue)))) {
                    Text.shell("Show records")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.places.card.records")
            }
            .onChange(of: place.id, initial: true) { nameFocused = true }
        }

        @ViewBuilder private func figures(_ place: NativePlaceRow) -> some View {
            figure {
                Text.shell("Total spent")
            } value: {
                OverviewAmount(
                    money: OverviewPresentation.money(place.total), estimated: place.isEstimated,
                    time: renderer.spending(place.life, money: place.total, estimated: place.isEstimated)
                )
                .accessibilityIdentifier("native.places.card.total")
            }
            figure {
                Text.shell("Records")
            } value: {
                Text(verbatim: place.recordCount.formatted(.number.locale(locale)))
            }
            figure {
                Text.shell("Latest record")
            } value: {
                Text(verbatim: NativePlacesText.day(place.latestRecord, locale: locale))
            }
        }

        private func figure<Label: View, Value: View>(
            @ViewBuilder label: () -> Label, @ViewBuilder value: () -> Value
        ) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                label().font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                value().lineLimit(1).fixedSize()
            }
            .accessibilityElement(children: .combine)
        }
    }

    struct NativePlacesSummary: View {
        let report: NativePlacesReport
        let access: NativeLocationAccess
        let session: NativePlacesSession
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                if report.places.isEmpty {
                    Text.shell("No expense in this period has a place.").font(Font.allo(.body, weight: .medium))
                        .accessibilityIdentifier("native.places.empty")
                    Text.shell("Add a place in the Location field of a record.")
                        .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                } else {
                    OverviewAmount(
                        money: OverviewPresentation.money(report.total), prominent: true, estimated: report.isEstimated,
                        time: figures.spending(report.life, money: report.total, estimated: report.isEstimated)
                    )
                    .accessibilityIdentifier("native.places.total")
                    Text.shell("spent at \(report.places.count) places")
                        .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                }
                Text(
                    verbatim: NativeAnalyticsText.caption(
                        status: report.status, covered: report.covered, locale: locale)
                )
                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                if report.usesConversion { NativePlacesConversionNote() }
                if access.showsOffNote {
                    Label {
                        Text.shell("Location is off. Saved places are shown.")
                    } icon: {
                        Image(systemName: "location.slash")
                    }
                    .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                    .accessibilityIdentifier("native.places.locationOff")
                }
                NativePlacesChips(report: report, session: session)
                if report.notOnMapCount > 0 {
                    NativePlacesNotOnMapRow(report: report)
                }
            }
        }
    }

    struct NativePlacesConversionNote: View {
        var body: some View {
            Text.shell("Converted at accepted rates.")
                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                .accessibilityIdentifier("native.places.conversion")
        }
    }

    struct NativePlacesChips: View {
        let report: NativePlacesReport
        let session: NativePlacesSession

        private var accountName: String? {
            session.filter.account.flatMap { id in report.filterAccounts.first { $0.id == id }?.name }
        }

        private var categoryName: String? {
            session.filter.category.flatMap { id in report.filterCategories.first { $0.id == id }?.name }
        }

        var body: some View {
            if session.filter.account != nil || session.filter.category != nil {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        if let name = accountName {
                            chip(name, id: "account") { session.filter.account = nil }
                        }
                        if let name = categoryName {
                            chip(name, id: "category") { session.filter.category = nil }
                        }
                    }
                }
            }
        }

        private func chip(_ name: String, id: String, remove: @escaping () -> Void) -> some View {
            Button(action: remove) {
                HStack(spacing: 4) {
                    Text(verbatim: name)
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                }
            }
            .buttonStyle(.actionCapsule)
            .accessibilityLabel(Text.shell("Remove \(name)"))
            .accessibilityIdentifier("native.places.filter.\(id)")
        }
    }

    struct NativePlacesNotOnMapRow: View {
        let report: NativePlacesReport
        @Figures private var figures

        private var total: ExactQuantity? {
            guard let noPlace = report.noPlace.total, let noPosition = report.noMapPosition.total else { return nil }
            do {
                return try noPlace.adding(noPosition)
            } catch {
                return nil
            }
        }

        var body: some View {
            NavigationLink(value: ShellRoute.analytics(.placesNotOnMap)) {
                LabeledContent {
                    OverviewAmount(
                        money: OverviewPresentation.money(total),
                        estimated: report.noPlace.isEstimated || report.noMapPosition.isEstimated,
                        time: figures.spending(
                            report.noPlace.life, report.noMapPosition.life, money: total,
                            estimated: report.noPlace.isEstimated || report.noMapPosition.isEstimated))
                } label: {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text.shell("Not on the map")
                            Text.shell("\(report.notOnMapCount) records")
                                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                        }
                    } icon: {
                        Image(systemName: "list.bullet")
                    }
                }
            }
            .accessibilityIdentifier("native.places.notOnMap")
        }
    }
#endif
