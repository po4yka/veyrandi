#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewRecentRecords: View {
        let snapshot: NativeOverviewSnapshot
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !hidden {
                let ids = OverviewRouteResolution.period(in: snapshot)
                if ids.count > 3 {
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .periodRecords)) {
                        Text.shell("\(ids.count) records").frame(minHeight: 44)
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.overview.periodRecords")
                } else if !ids.isEmpty, let book = ledger.book {
                    let events = book.events.filter { ids.contains($0.id) }
                        .sorted(by: NativeTransactionQuery.newestFirst)
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(events, id: \.id) { event in
                            NavigationLink(
                                value: ShellRoute.transactionEvent(
                                    root: routeRoot, spaceID: ledger.spaceID.rawValue, eventID: event.id.rawValue)
                            ) {
                                NativeTransactionRow(event: event).frame(minHeight: 44).contentShape(.rect)
                            }
                            .buttonStyle(.lumenRowPress)
                            .accessibilityIdentifier(
                                ids.count == 1
                                    ? "native.overview.firstRecord" : "native.overview.record.\(event.id.rawValue)")
                        }
                    }
                }
            }
        }
    }

    extension SummaryChip {
        static func categoryTitle(_ id: UUID?, in book: LedgerBook?, locale: Locale) -> SummaryChip? {
            guard let id else {
                return .init(kind: .uncategorized, name: Localizer(locale: locale)("Uncategorized"))
            }
            guard let stored = book?.catalog.categories.first(where: { $0.id.rawValue == id }) else { return nil }
            return .init(
                kind: .category(stored.id, color: OverviewColors.category(stored.color)), name: stored.name,
                glyph: stored.icon.rawValue)
        }
    }

    struct NativeOverviewSourceRecords: View {
        @Environment(\.nativeOverviewRouteRoot) var routeRoot
        let eventIDs: Set<EntityID<LedgerEvent>>
        let title: String
        var category: OverviewRoute.CategorySelector?
        var report: NativeAnalyticsReport?
        @Figures private var figures
        var reportCategory: NativeOverviewCategory?
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.locale) var locale

        private var titleChip: SummaryChip? {
            guard let category, !category.isOther else { return nil }
            return .categoryTitle(category.categoryID, in: ledger.book, locale: locale)
        }
        var events: [LedgerEvent] {
            (ledger.book?.events ?? []).filter { eventIDs.contains($0.id) && $0.metadata.state.hasFinancialEffect }
                .sorted(by: NativeTransactionQuery.newestFirst)
        }

        var body: some View {
            let events = events
            return List {
                if !amountsHidden, let titleChip { NativeTitleChip(chip: titleChip) }
                if let report, let reportCategory {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(verbatim: OverviewPresentation.period(report.covered, locale: locale)).font(
                            Font.allo(.subheadline))
                        if !amountsHidden {
                            NativeAnalyticsReportNotice(report: report, category: reportCategory)
                            LumenMoneyText(
                                money: reportCategory.complete
                                    ? OverviewPresentation.money(reportCategory.amount) : nil,
                                estimated: reportCategory.isEstimated,
                                time: reportCategory.complete
                                    ? figures.text(
                                        FigureEntry(
                                            hours: NativeAnalyticsHours.of(report, figures)?.categories[
                                                reportCategory.categoryID],
                                            money: reportCategory.amount.value, as: .level,
                                            estimated: reportCategory.isEstimated)) : nil)
                        }
                    }
                    .lumenOpenRows()
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("native.analytics.categorySummary")
                }
                if events.isEmpty {
                    Text.shell("No matching records").lumenOpenRows()
                }
                ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                    NavigationLink(
                        value: ShellRoute.transactionEvent(
                            root: routeRoot, spaceID: ledger.spaceID.rawValue, eventID: event.id.rawValue)
                    ) {
                        NativeTransactionRow(event: event)
                    }
                    .accessibilityIdentifier("native.overview.source." + event.id.rawValue.uuidString)
                    .lumenListRow(.init(index: index, count: events.count))
                }
            }
            .lumenPage()
            .navigationTitle(Text.shell(LocalizedStringKey(title))).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.overview.sources")
        }
    }
#endif
