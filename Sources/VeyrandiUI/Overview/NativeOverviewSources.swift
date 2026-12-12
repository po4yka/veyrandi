#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
            guard let id = category.categoryID else {
                return .init(kind: .uncategorized, name: Localizer(locale: locale)("Uncategorized"))
            }
            guard let stored = ledger.book?.catalog.categories.first(where: { $0.id.rawValue == id }) else {
                return nil
            }
            return .init(
                kind: .category(stored.id, color: OverviewColors.category(stored.color)), name: stored.name,
                glyph: stored.icon.rawValue)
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
                        Text(verbatim: OverviewPresentation.period(report.covered, locale: locale)).font(.subheadline)
                        if !amountsHidden {
                            NativeAnalyticsReportNotice(report: report, category: reportCategory)
                            LumenMoneyText(
                                money: reportCategory.complete
                                    ? OverviewPresentation.money(reportCategory.amount) : nil,
                                estimated: reportCategory.isEstimated,
                                time: reportCategory.complete
                                    ? figures.text(
                                        FigureEntry(
                                            hours: NativeAnalyticsHours.of(report, figures.basis)?.categories[
                                                reportCategory.categoryID],
                                            money: reportCategory.amount.value, as: .level)) : nil)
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

    struct NativeOverviewDaysList: View {
        @Environment(\.nativeOverviewRouteRoot) var routeRoot
        let snapshot: NativeOverviewSnapshot
        let weekly: Bool
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeOverviewSnapshotSession) private var snapshots
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) var locale
        @Figures private var figures
        var body: some View {
            LumenList {
                Text(
                    verbatim: OverviewPresentation.period(
                        weekly ? snapshot.week.period : snapshot.query.period, locale: locale
                    )
                )
                ForEach(
                    (weekly ? snapshot.week.days : snapshot.days).filter { $0.canSelect && !$0.eventIDs.isEmpty },
                    id: \.date
                ) { day in
                    if weekly {
                        NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .dayRecords(day.date))) {
                            dayLabel(day)
                        }
                    } else {
                        Button {
                            snapshots?.selectedDay = day.date
                            dismiss()
                        } label: {
                            dayLabel(day)
                        }
                    }
                }
            }
            .navigationTitle(Text.shell(weekly ? "Week" : "Daily expense")).toolbarTitleDisplayMode(.inline)
        }

        private func dayLabel(_ day: NativeOverviewDay) -> some View {
            HStack {
                if let date = NativeFinancialDay.display(day.date) {
                    Text(date, format: .dateTime.weekday().day().month())
                }
                Spacer()
                OverviewAmount(
                    money: day.complete ? OverviewPresentation.money(day.netSpending) : nil,
                    estimated: day.expenseEstimated,
                    time: day.time(figures)?.spent)
            }
        }
    }
    struct NativeOverviewAccounts: View {
        let snapshot: NativeOverviewSnapshot
        let showHistory: Bool
        let onAddAccount: () -> Void
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(ShellState.self) var shell
        @Environment(\.amountsHidden) var hidden
        @ScaledMetric(relativeTo: .body) private var scaledMarkSide: CGFloat = 40
        private var markSide: CGFloat { min(scaledMarkSide, 54) }

        private struct AccountGroup: Identifiable {
            let type: AccountType?
            let units: [AccountUnit]
            var id: String { type?.rawValue ?? "" }
        }

        private func groups(_ book: LedgerBook) -> [AccountGroup] {
            let units = book.units.filter { $0.metadata.state.isActive }
            if hidden { return [AccountGroup(type: nil, units: units)] }
            let types = Dictionary(book.accounts.map { ($0.id, $0.type) }, uniquingKeysWith: { first, _ in first })
            let order: [AccountType?] = AccountType.allCases.map(Optional.some) + [nil]
            return order.compactMap { type in
                let members = units.filter { types[$0.account.id] == type }
                return members.isEmpty ? nil : AccountGroup(type: type, units: members)
            }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 0) {
                NavigationLink(value: ShellRoute.accounts(root: .overview, spaceID: ledger.spaceID.rawValue)) {
                    OverviewSectionTitle(key: "Accounts")
                }
                NativeBalanceDate(cutoff: snapshot.query.today).font(.caption)
                if let book = ledger.book {
                    let groups = groups(book)
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(groups) { group in
                            if groups.count > 1, let type = group.type { groupHeader(type) }
                            ForEach(group.units, id: \.id) { unit in accountButton(unit, in: book) }
                        }
                    }
                    .padding(.top, 8)
                }
                addAccount
                if showHistory {
                    NavigationLink(value: ledger.spaceID.overviewRoute(.capitalHistory)) {
                        Text.shell("Net worth history").frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("native.overview.tile.netWorth")
                }
            }
        }

        private func groupHeader(_ type: AccountType) -> some View {
            HStack(spacing: 10) {
                Text.shell(LocalizedStringKey(type.rawValue.capitalized))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Lumen.secondaryInk)
                    .accessibilityAddTraits(.isHeader)
                Rectangle().fill(.separator).frame(height: 1).accessibilityHidden(true)
            }
            .padding(.top, 16).padding(.bottom, 4)
        }

        private func accountButton(_ unit: AccountUnit, in book: LedgerBook) -> some View {
            Button {
                shell.open(.accountUnit(root: .overview, spaceID: ledger.spaceID.rawValue, unitID: unit.id.rawValue))
            } label: {
                NativeOverviewAccountRow(book: book, unit: unit, cutoff: snapshot.query.today).lumenUnitPhase()
            }
            .buttonStyle(.lumenRowPress)
            .accessibilityIdentifier("native.account.\(unit.id.rawValue.uuidString)")
        }

        private var addAccount: some View {
            Button(action: onAddAccount) {
                HStack(spacing: 12) {
                    Image(systemName: "plus")
                        .font(.footnote.weight(.bold))
                        .frame(width: markSide, height: markSide)
                        .overlay {
                            RoundedRectangle(cornerRadius: Lumen.innerRadius * 0.85, style: .continuous)
                                .strokeBorder(.tint, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        }
                        .accessibilityHidden(true)
                    Text.shell("Add account").font(.body.weight(.medium))
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.tint)
                .frame(minHeight: 60)
                .contentShape(.rect)
            }
            .buttonStyle(.lumenRowPress)
            .accessibilityIdentifier("native.accounts.add").nativeWriteControl()
        }
    }
#endif
