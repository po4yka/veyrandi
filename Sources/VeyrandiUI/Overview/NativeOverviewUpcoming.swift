#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewUpcomingSection: View {
        @Environment(\.nativeOverviewRouteRoot) var routeRoot
        let snapshot: NativeOverviewSnapshot
        @Environment(ShellState.self) var shell
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State var selectedDay: FinancialDate?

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
                    if snapshot.upcoming.contains(where: \.isScheduledPayment) {
                        NativeOverviewUpcomingSummary(
                            items: snapshot.upcoming, today: ledger.financialDay(referenceDate), size: .card,
                            scope: "Next 14 days")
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
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            LumenList {
                Text.shell("Next 14 days")
                NativeOverviewUpcomingSummary(items: snapshot.upcoming, today: ledger.financialDay(referenceDate))
                Text.shell("Schedule estimates do not confirm payment.")
                Section {
                    ForEach(snapshot.upcoming.filter { $0.kind != .recorded }, id: \.id) {
                        NativeOverviewUpcomingRow(item: $0)
                    }
                } header: {
                    Text.shell(
                        snapshot.upcoming.contains(where: \.isScheduledIncome)
                            ? "Scheduled payments and income" : "Scheduled payments"
                    ).foregroundStyle(Lumen.secondaryInk)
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
            .navigationTitle(Text.shell("Upcoming")).toolbarTitleDisplayMode(.inline)
        }
    }

    struct NativeOverviewUpcomingRow: View {
        @Environment(\.nativeOverviewRouteRoot) var routeRoot
        let item: NativeOverviewUpcoming
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) var hidden
        @Environment(\.locale) var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Figures private var figures
        var title: String {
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
                    LumenMoneyText(
                        money: item.amount, size: .row, signed: item.isScheduledIncome, estimated: item.isEstimated,
                        time: lifeTime
                    )
                    .layoutPriority(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 8)
            .frame(minHeight: 58)
            .contentShape(.rect)
        }

        private var lifeTime: (shown: String, spoken: String)? {
            guard let amount = item.amount, let today = ledger.financialDay(referenceDate) else { return nil }
            return figures.text(
                amount, on: min(item.date, today), as: item.recordPurpose == .income ? .income : .cost,
                estimated: item.isEstimated)
        }

        private var rowLayout: AnyLayout {
            textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(spacing: 0))
        }

        private var descriptiveText: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(
                    verbatim: hidden ? Localizer(locale: locale)(item.isScheduledIncome ? "Income" : "Payment") : title
                )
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

        var kind: some View {
            Text.shell(item.kind == .recorded ? "Recorded" : "Scheduled")
                .font(.footnote).foregroundStyle(Lumen.secondaryInk)
        }

        @ViewBuilder private var when: some View {
            let today = ledger.financialDay(referenceDate)
            if let relative = NativeUpcomingDay.relative(item.date, today: today, locale: locale) {
                LumenDueChip(text: relative, near: today.map { (0...1).contains($0.days(to: item.date)) } ?? false)
            } else if let date = NativeFinancialDay.display(item.date) {
                LumenDueChip(text: date.formatted(.dateTime.locale(locale).weekday().day().month()))
            }
        }
    }
#endif
