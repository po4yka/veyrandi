#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewSourceRecords: View {
        let eventIDs: Set<EntityID<LedgerEvent>>
        let title: String
        @Environment(NativeLedgerSession.self) private var ledger
        private var events: [LedgerEvent] {
            (ledger.book?.events ?? []).filter { eventIDs.contains($0.id) && $0.metadata.state.hasFinancialEffect }
                .sorted { $0.dates.financialDate > $1.dates.financialDate }
        }

        var body: some View {
            List {
                if events.isEmpty {
                    Text.shell("No matching records")
                }
                ForEach(events, id: \.id) { event in
                    NavigationLink {
                        NativeTransactionDetail(spaceID: ledger.spaceID.rawValue, eventID: event.id.rawValue)
                    } label: {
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
        let snapshot: NativeOverviewSnapshot
        let weekly: Bool
        var selection: Binding<FinancialDate?>?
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
                    if let selection {
                        Button {
                            selection.wrappedValue = day.date; dismiss()
                        } label: {
                            dayLabel(day)
                        }
                    } else {
                        NavigationLink {
                            NativeOverviewSourceRecords(eventIDs: Set(day.eventIDs), title: "Operations")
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
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                NavigationLink {
                    NativeAccountList(root: .overview) { EmptyView() }
                } label: {
                    OverviewSectionTitle(key: "Accounts")
                }
                if let date = NativeFinancialDay.display(snapshot.query.today) {
                    Text(date, format: .dateTime.day().month().year()).font(.caption).foregroundStyle(.secondary)
                }
                ForEach(ledger.book?.units.filter { $0.metadata.state.isActive } ?? [], id: \.id) { unit in
                    NavigationLink {
                        NativeAccountDetail(spaceID: ledger.spaceID.rawValue, unitID: unit.id.rawValue)
                    } label: {
                        HStack {
                            Image("wallet", bundle: .module).frame(width: 28, height: 28)
                            VStack(alignment: .leading) {
                                Text(verbatim: hidden ? Localizer(locale: locale)("Account") : accountName(unit))
                                Text(verbatim: unit.currency.code).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            OverviewAmount(money: balance(unit))
                            Image(systemName: "chevron.forward").font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(minHeight: 52).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    Divider()
                }
            }
        }

        private func accountName(_ unit: AccountUnit) -> String {
            ledger.book?.accounts.first { $0.id == unit.account.id }?.name ?? unit.currency.code
        }

        private func balance(_ unit: AccountUnit) -> Money? {
            guard
                let result = try? ledger.book?.balance(
                    for: .init(spaceID: ledger.spaceID, id: unit.id), asOf: snapshot.query.today
                ),
                case let .anchored(amount) = result.basis
            else { return nil }
            return amount
        }
    }

    struct NativeOverviewUpcomingSection: View {
        let snapshot: NativeOverviewSnapshot
        @Environment(ShellState.self) private var shell
        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                NavigationLink {
                    NativeOverviewUpcomingList(snapshot: snapshot)
                } label: {
                    OverviewSectionTitle(key: "Upcoming")
                }
                Text.shell("Next 14 days").font(.caption).foregroundStyle(.secondary)
                NativeOverviewUpcomingSummary(items: snapshot.upcoming)
                Text.shell("\(snapshot.upcoming.count) upcoming items").font(.subheadline)
                Text.shell("Schedule estimates do not confirm payment.").font(.subheadline).foregroundStyle(.secondary)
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
        let item: NativeOverviewUpcoming
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        private var title: String {
            guard let eventID = item.eventID,
                let event = ledger.book?.events.first(where: { $0.id == eventID })
            else { return item.title }
            return event.content.note ?? Localizer(locale: locale)("Recorded transaction")
        }

        var body: some View {
            NavigationLink {
                if let id = item.subscriptionID {
                    NativeSubscriptionDetail(ownerID: id)
                } else if let id = item.eventID {
                    NativeTransactionDetail(spaceID: ledger.spaceID.rawValue, eventID: id.rawValue)
                }
            } label: {
                HStack {
                    Image(systemName: "calendar").frame(width: 32, height: 32)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(verbatim: hidden ? Localizer(locale: locale)("Payment") : title)
                        Text.shell(item.kind == .recorded ? "Recorded" : "Scheduled")
                            .font(.caption).foregroundStyle(.secondary)
                        if let date = NativeFinancialDay.display(item.date) {
                            Text(date, format: .dateTime.weekday().day().month()).font(.subheadline).foregroundStyle(
                                .secondary
                            )
                        }
                    }
                    Spacer()
                    OverviewAmount(money: item.amount)
                }
                .frame(minHeight: 58)
            }
            .buttonStyle(.plain)
        }
    }
#endif
