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
            let events = events
            return List {
                if let titleChip { NativeTitleChip(chip: titleChip) }
                if events.isEmpty {
                    Text.shell("No matching records").lumenListRow(.only)
                }
                // The record rows state their place, so the list stays lazy.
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
                Group {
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
                .lumenListRows()
            }
            .lumenPage()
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
    /// The Overview Accounts card: a wallet list of the active accounts, grouped by account type. Each account has
    /// its own color on its monogram; the balances align in one column at the trailing edge. A pressed row shows a
    /// raised cell.
    struct NativeOverviewAccounts: View {
        let snapshot: NativeOverviewSnapshot
        let onAddAccount: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @ScaledMetric(relativeTo: .body) private var scaledMarkSide: CGFloat = 40
        /// The monogram side; it stops growing with the monogram (`LumenAccountMonogram.largest`).
        private var markSide: CGFloat { min(scaledMarkSide, 54) }

        /// One account type and its active accounts, in the stored order. Units without an account come last.
        private struct AccountGroup: Identifiable {
            let type: AccountType?
            let units: [AccountUnit]
            var id: String { type?.rawValue ?? "" }
        }

        private func groups(_ book: LedgerBook) -> [AccountGroup] {
            let units = book.units.filter { $0.metadata.state.isActive }
            // Hidden mode numbers the accounts in the stored order, so it keeps that order and shows no type.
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
            }
        }

        /// The name of an account type and a hairline to the trailing edge, so that a group reads as one shelf.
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
                LumenAccountRow(book: book, unit: unit, cutoff: snapshot.query.today)
            }
            .buttonStyle(.lumenRowPress)
            .accessibilityIdentifier("native.account.\(unit.id.rawValue.uuidString)")
        }

        /// The last wallet slot: a dashed mark with a plus, in the place of the next account.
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

    struct NativeOverviewUpcomingSection: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let snapshot: NativeOverviewSnapshot
        @Environment(ShellState.self) private var shell
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        /// The runway day whose rows the card shows; `nil` shows the next three rows.
        @State private var selectedDay: FinancialDate?

        private var rows: [NativeOverviewUpcoming] {
            if let selectedDay {
                let day = snapshot.upcoming.filter { $0.date == selectedDay }
                if !day.isEmpty { return day }
            }
            return Array(snapshot.upcoming.prefix(3))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .upcoming)) {
                        OverviewSectionTitle(key: "Upcoming")
                    }
                    if snapshot.upcoming.contains(where: { $0.kind != .recorded }) {
                        NativeOverviewUpcomingSummary(items: snapshot.upcoming, size: .card, scope: "Next 14 days")
                    } else {
                        Text.shell("Next 14 days").font(.caption).foregroundStyle(Lumen.secondaryInk)
                    }
                }
                NativeOverviewRunway(selection: $selectedDay, selectable: Set(snapshot.upcoming.map(\.date)))
                if snapshot.upcoming.isEmpty {
                    empty
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(rows, id: \.id) { item in
                            NativeOverviewUpcomingRow(item: item)
                                .transition(.opacity)
                        }
                    }
                }
            }
        }

        private var empty: some View {
            VStack(alignment: .leading, spacing: 10) {
                Text.shell("No upcoming payments").font(.body).foregroundStyle(Lumen.secondaryInk)
                Button {
                    shell.selection = .planning
                } label: {
                    Text.shell("Plan a payment")
                }.buttonStyle(.actionCapsule)
            }
        }
    }

    struct NativeOverviewUpcomingList: View {
        let snapshot: NativeOverviewSnapshot
        var body: some View {
            List {
                Group {
                    Text.shell("Next 14 days")
                    NativeOverviewUpcomingSummary(items: snapshot.upcoming)
                    Text.shell("Schedule estimates do not confirm payment.")
                    Section {
                        ForEach(snapshot.upcoming.filter { $0.kind != .recorded }, id: \.id) {
                            NativeOverviewUpcomingRow(item: $0)
                        }
                    } header: {
                        Text.shell("Scheduled payments").foregroundStyle(Lumen.secondaryInk)
                    }
                    Section {
                        Text.shell("Recorded future operations are already included in the ledger.")
                        ForEach(snapshot.upcoming.filter { $0.kind == .recorded }, id: \.id) {
                            NativeOverviewUpcomingRow(item: $0)
                        }
                    } header: {
                        Text.shell("Recorded future operations").foregroundStyle(Lumen.secondaryInk)
                    }
                }
                .lumenListRows()
            }
            .lumenPage()
            .navigationTitle(Text.shell("Upcoming")).toolbarTitleDisplayMode(.inline)
        }
    }

    struct NativeOverviewUpcomingRow: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let item: NativeOverviewUpcoming
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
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
            if let route {
                NavigationLink(value: route) { row }.buttonStyle(.lumenRowPress)
            } else {
                row
            }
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
            HStack(alignment: textSize.isAccessibilitySize ? .top : .center, spacing: 12) {
                mark
                rowLayout {
                    descriptiveText
                    if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                    LumenMoneyText(money: item.amount, size: .row, estimated: item.isEstimated).layoutPriority(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 8)
            .frame(minHeight: 58)
            .contentShape(.rect)
        }

        private var rowLayout: AnyLayout {
            textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(spacing: 0))
        }

        private var descriptiveText: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: hidden ? Localizer(locale: locale)("Payment") : title)
                    .font(.body.weight(.medium)).foregroundStyle(.primary)
                    .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        when
                        kind
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        when
                        kind
                    }
                }
            }
        }

        private var kind: some View {
            Text.shell(item.kind == .recorded ? "Recorded" : "Scheduled")
                .font(.footnote).foregroundStyle(Lumen.secondaryInk)
        }

        /// The due cue: "Today", "Tomorrow", "In 3 days", or the date of a day a week or more away. Today and
        /// tomorrow take the tint.
        @ViewBuilder private var when: some View {
            let today = NativeFinancialDay.current(referenceDate)
            if let relative = NativeUpcomingDay.relative(item.date, today: today, locale: locale) {
                LumenDueChip(text: relative, near: today.map { (0...1).contains($0.days(to: item.date)) } ?? false)
            } else if let date = NativeFinancialDay.display(item.date) {
                LumenDueChip(text: date.formatted(.dateTime.locale(locale).weekday().day().month()))
            }
        }
    }
#endif
