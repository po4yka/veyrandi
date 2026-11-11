#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewSourceRecords: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let eventIDs: Set<EntityID<LedgerEvent>>
        let title: String
        /// The category of a category page, for its title chip. The Other group has none.
        var category: OverviewRoute.CategorySelector?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale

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
        private var events: [LedgerEvent] {
            (ledger.book?.events ?? []).filter { eventIDs.contains($0.id) && $0.metadata.state.hasFinancialEffect }
                .sorted { $0.dates.financialDate > $1.dates.financialDate }
        }

        var body: some View {
            List {
                if let titleChip { NativeTitleChip(chip: titleChip) }
                if events.isEmpty {
                    Text.shell("No matching records")
                }
                ForEach(events, id: \.id) { event in
                    NavigationLink(
                        value: ShellRoute.transactionEvent(
                            root: routeRoot, spaceID: ledger.spaceID.rawValue, eventID: event.id.rawValue)
                    ) {
                        NativeTransactionRow(event: event)
                    }
                    .accessibilityIdentifier("native.overview.source." + event.id.rawValue.uuidString)
                }
            }
            .navigationTitle(Text.shell(LocalizedStringKey(title))).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.overview.sources")
        }
    }

    struct NativeOverviewDaysList: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let snapshot: NativeOverviewSnapshot
        let weekly: Bool
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewSnapshotSession) private var snapshots
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        var body: some View {
            List {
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
                        // The month list selects the day on the daily chart, which offers the records of the day.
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
                    money: day.complete ? OverviewPresentation.money(day.netSpending) : nil, estimated: day.isEstimated)
            }
        }
    }

    struct NativeOverviewAccounts: View {
        let snapshot: NativeOverviewSnapshot
        let onAddAccount: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                NavigationLink(value: ShellRoute.accounts(root: .overview, spaceID: ledger.spaceID.rawValue)) {
                    OverviewSectionTitle(key: "Accounts")
                }
                if let book = ledger.book {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(book.units.filter { $0.metadata.state.isActive }, id: \.id) { unit in
                            VStack(alignment: .leading, spacing: 12) {
                                Button {
                                    shell.open(
                                        .accountUnit(
                                            root: .overview, spaceID: ledger.spaceID.rawValue, unitID: unit.id.rawValue)
                                    )
                                } label: {
                                    HStack {
                                        NativeAccountRow(book: book, unit: unit, cutoff: snapshot.query.today)
                                        Image(systemName: "chevron.forward")
                                            .font(.caption).foregroundStyle(.secondary).accessibilityHidden(true)
                                    }
                                    .frame(minHeight: 52).contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("native.account.\(unit.id.rawValue.uuidString)")
                                Divider()
                            }
                        }
                    }
                }
                NativeBalanceDate(cutoff: snapshot.query.today).font(.caption)
                Button(action: onAddAccount) {
                    Text.shell("Add account").frame(minHeight: 44)
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.accounts.add").nativeWriteControl()
            }
        }
    }

    struct NativeOverviewUpcomingSection: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let snapshot: NativeOverviewSnapshot
        @Environment(ShellState.self) private var shell
        @Environment(NativeLedgerSession.self) private var ledger
        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .upcoming)) {
                    OverviewSectionTitle(key: "Upcoming")
                }
                Text.shell("Next 14 days").font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                NativeOverviewUpcomingSummary(items: snapshot.upcoming)
                NativeOverviewRunway()
                Text.shell("\(snapshot.upcoming.count) upcoming items").font(.subheadline)
                Text.shell("Schedule estimates do not confirm payment.").font(.subheadline).foregroundStyle(
                    OverviewColors.secondaryLabel)
                if snapshot.upcoming.isEmpty {
                    Text.shell("No upcoming payments")
                    Button {
                        shell.selection = .planning
                    } label: {
                        Text.shell("Plan a payment")
                    }.buttonStyle(.actionCapsule)
                }
                ForEach(Array(snapshot.upcoming.prefix(3)), id: \.id) { item in NativeOverviewUpcomingRow(item: item) }
            }
        }
    }

    struct NativeOverviewUpcomingList: View {
        let snapshot: NativeOverviewSnapshot
        var body: some View {
            List {
                Text.shell("Next 14 days")
                NativeOverviewUpcomingSummary(items: snapshot.upcoming)
                Text.shell("Schedule estimates do not confirm payment.")
                Section {
                    ForEach(snapshot.upcoming.filter { $0.kind == .subscription }, id: \.id) {
                        NativeOverviewUpcomingRow(item: $0)
                    }
                } header: {
                    Text.shell("Scheduled payments")
                }
                Section {
                    Text.shell("Recorded future operations are already included in the ledger.")
                    ForEach(snapshot.upcoming.filter { $0.kind == .recorded }, id: \.id) {
                        NativeOverviewUpcomingRow(item: $0)
                    }
                } header: {
                    Text.shell("Recorded future operations")
                }
            }
            .navigationTitle(Text.shell("Upcoming")).toolbarTitleDisplayMode(.inline)
        }
    }

    struct NativeOverviewUpcomingRow: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let item: NativeOverviewUpcoming
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        private var title: String {
            guard let eventID = item.eventID,
                let event = ledger.book?.events.first(where: { $0.id == eventID })
            else { return item.title }
            return event.content.note ?? Localizer(locale: locale)("Recorded transaction")
        }

        private var route: ShellRoute? {
            if let id = item.subscriptionID {
                return .subscription(root: routeRoot, spaceID: ledger.spaceID.rawValue, ownerID: id.rawValue)
            }
            if let id = item.eventID {
                return .transactionEvent(root: routeRoot, spaceID: ledger.spaceID.rawValue, eventID: id.rawValue)
            }
            return nil
        }

        var body: some View {
            Group {
                if let route {
                    NavigationLink(value: route) { row }
                } else {
                    row
                }
            }
            .buttonStyle(.plain)
        }

        private var subscriptionIdentity: NativeEntityIdentity {
            guard let id = item.subscriptionID, let book = ledger.book,
                let plan = book.planning.subscriptions.first(where: { $0.subscription.id == id })
            else { return .subscription(nil) }
            return .subscription(plan.subscription, in: book)
        }

        /// A scheduled charge shows the ring; a future-dated record keeps the filled tile (DESIGN.md section 5).
        @ViewBuilder private var mark: some View {
            if let id = item.eventID, let book = ledger.book, let event = book.events.first(where: { $0.id == id }) {
                NativeEntityMark(identity: .record(event, in: book))
            } else {
                NativeEntityMark(identity: subscriptionIdentity, form: .ring)
            }
        }

        private var row: some View {
            HStack(alignment: textSize.isAccessibilitySize ? .top : .center) {
                mark
                rowLayout {
                    descriptiveText
                    if !textSize.isAccessibilitySize { Spacer() }
                    OverviewAmount(money: item.amount, estimated: item.isEstimated)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 58)
        }

        private var rowLayout: AnyLayout {
            textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout())
        }

        private var descriptiveText: some View {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: hidden ? Localizer(locale: locale)("Payment") : title)
                Text.shell(item.kind == .recorded ? "Recorded" : "Scheduled")
                    .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                if let date = NativeFinancialDay.display(item.date) {
                    Text(date, format: .dateTime.weekday().day().month()).font(.subheadline).foregroundStyle(
                        OverviewColors.secondaryLabel)
                }
            }
        }
    }
#endif
