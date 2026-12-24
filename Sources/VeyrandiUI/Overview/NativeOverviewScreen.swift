#if os(iOS)
    import Combine
    public import Foundation
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewInput: Hashable {
        let read: FinancialEngineRead
        let query: NativeOverviewQuery

        static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.read.basis == rhs.read.basis && lhs.query == rhs.query
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(read.basis)
            hasher.combine(query)
        }
    }

    struct NativeOverviewScreen: View {
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeRootNotice) private var notice
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.nativeOverviewSnapshotSession) private var snapshots
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.horizontalSizeClass) private var widthClass
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeOverviewValuationInstant) private var valuationInstant
        @State private var appliedReference: Date?
        @State private var snapshot: NativeOverviewSnapshot?
        @State private var failed = false
        @State private var customize = false
        @State private var addingAccount = false
        @State private var addingGoal = false
        @State private var chartMotion = NativeOverviewChartMotion()
        @State private var monthSteps = 0
        @State private var outgoing: FinancialDateRange?
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(\.nativeLongevity) private var longevity

        private var input: NativeOverviewInput? {
            guard let read = ledger?.financialRead, let currency = currency?.value?.reportingCurrency,
                let period = OverviewPresentation.month(containing: shell.month(reference: referenceDate)),
                let today = NativeFinancialDay.from(referenceDate ?? shell.now),
                let query = NativeOverviewQuery.value(
                    period: period, today: today,
                    firstWeekday: referenceDate == nil ? (locale.calendar.firstWeekday + 5) % 7 + 1 : 1,
                    reportingCurrency: currency,
                    valuation: .init(
                        rates: self.currency?.value?.activeRates ?? [],
                        instant: valuationInstant ?? shell.now, timeZone: .current))
            else { return nil }
            return .init(read: read, query: query)
        }

        private var current: NativeOverviewSnapshot? {
            guard let snapshot, !failed, let query = input?.query,
                snapshot.query.period == query.period || snapshot.query.period == outgoing,
                snapshot.query.reportingCurrency == query.reportingCurrency
            else { return nil }
            return snapshot
        }

        private var isLoading: Bool {
            ledger?.book == nil || (input != nil && current == nil && !failed)
        }

        var blocks: [DashboardBlock] {
            NativeLongevityOverview.shown(
                content?.value?.blocks ?? NativeOverviewState.defaultBlocks, available: longevity?.model.count != nil)
        }

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if let notice {
                        notice.accessibilityElement(children: .contain).accessibilityIdentifier("shell.rootNotice")
                    }
                    leadSheet
                    if !isLoading { page }
                }
            }
            #if DEBUG
                .modifier(NativeOverviewScrollProbe())
            #endif
            .accessibilityIdentifier("native.accounts")
            .rootChrome(for: .overview, mood: mood)
            .environment(\.lumenLightIsReady, snapshot != nil || !isLoading)
            .environment(\.overviewCustomizePresentation, $customize)
            .sheet(isPresented: $customize) { NativeOverviewCustomization() }
            .sheet(isPresented: $addingAccount) {
                if let ledger {
                    NativeSetupView(
                        purpose: .additionalAccount, now: ledger.instant(nil), onAccepted: { addingAccount = false })
                }
            }
            .sheet(isPresented: $addingGoal) {
                if let ledger {
                    NativeGoalForm(
                        input: .init(spaceID: ledger.spaceID), locale: locale, draft: nil, now: ledger.instant(nil))
                }
            }
            .task(id: input) { await reload() }
            .onChange(of: current, initial: true) { _, value in snapshots?.publish(value) }
            .task(id: ledger?.spaceID) {
                guard ledger != nil else { return }
                if let referenceDate, appliedReference != referenceDate {
                    appliedReference = referenceDate
                    shell.followCurrentMonth()
                }
                await content?.load()
            }
            .onDisappear { outgoing = nil }
            .nativeScrubHaptic(monthSteps == 0 ? nil : monthSteps)
            .modifier(NativeOverviewDayCountOffer(now: referenceDate ?? shell.now))
        }

        @ViewBuilder private var calculatedContent: some View {
            if let snapshot = current {
                dashboard(snapshot)
                    .environment(\.nativeOverviewReferenceDate, referenceDate ?? shell.now)
                if snapshot.hasMissingValues {
                    NavigationLink(value: snapshot.basis.spaceID.overviewRoute(.unavailableValues)) {
                        Label {
                            Text.shell("Review unavailable values")
                        } icon: {
                            Image(systemName: "info.circle")
                        }
                    }
                    .accessibilityIdentifier("native.overview.unavailable")
                }
            } else if failed {
                Text.shell("Overview could not be calculated. Your records are kept.")
                Button {
                    Task { await reload() }
                } label: {
                    Text.shell("Retry")
                }
                .buttonStyle(.actionCapsule)
            } else {
                Text.shell("Choose a reporting currency to see Overview.")
                Button {
                    shell.present(.settings, from: "native.overview.currencySettings")
                } label: {
                    Text.shell("Currency and rates")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.overview.currencySettings")
                .returnSheetFocus(destination: .overview, origin: "native.overview.currencySettings")
            }
        }

        @ViewBuilder private func dashboard(_ snapshot: NativeOverviewSnapshot) -> some View {
            let visible = Array(visibleBlocks.dropFirst(leadBlock == nil ? 0 : 1))
            let sectionStarts = Array(
                visible.enumerated().filter { index, block in
                    !block.kind.isOverviewTile || index == 0 || !visible[index - 1].kind.isOverviewTile
                })
            if visibleBlocks.isEmpty {
                Text.shell("All blocks are hidden. Add a block in Customize Overview.")
            }
            if !visible.isEmpty {
                NativeOverviewBlockLayout(
                    minimumColumn: textSize.isAccessibilitySize ? .infinity : minimumColumnWidth, spacing: Lumen.cardGap
                ) {
                    ForEach(sectionStarts, id: \.element.kind) { index, block in
                        if block.kind.isOverviewTile {
                            let run = Array(visible.dropFirst(index).prefix(while: { $0.kind.isOverviewTile }))
                            NativeOverviewTileRun(
                                run: run, snapshot: snapshot, minimumWidth: minimumTileWidth,
                                maximumColumns: isRegularWidth ? 3 : .max,
                                singleColumn: textSize.isAccessibilitySize, addGoal: { addingGoal = true }
                            )
                            .layoutValue(key: NativeOverviewBlockSpans.self, value: true)
                        } else {
                            blockCell(block.kind, snapshot: snapshot, lead: false)
                        }
                    }
                }
            }
        }

        @ViewBuilder private func blockView(
            _ kind: DashboardBlockKind, snapshot: NativeOverviewSnapshot, lead: Bool
        ) -> some View {
            switch kind {
            case .cashFlow:
                NativeOverviewCashFlow(snapshot: snapshot, lead: lead, motion: chartMotion).lumenUnitPhase()
            case .accounts:
                NativeOverviewAccounts(
                    snapshot: snapshot, showHistory: compactHistory, onAddAccount: { addingAccount = true })
            case .upcomingPayments: NativeOverviewUpcomingSection(snapshot: snapshot)
            case .categories: NativeOverviewCategories(snapshot: snapshot, weekly: false)
            case .context: NativeOverviewTripsSection()
            case .insights: NativeOverviewInsightSection()
            case .dayCount: NativeOverviewDayCount(now: referenceDate ?? shell.now)
            default: NativeOverviewOptionalSection(kind: kind, snapshot: snapshot)
            }
        }
    }

    extension NativeOverviewScreen {
        fileprivate var leadSheet: some View {
            VStack(alignment: .leading, spacing: 28) {
                NativeRootHeader(placement: .scroll, period: AnyView(monthPicker), showsUnitSwitch: true)
                    .padding(.horizontal, -Lumen.pageMargin)
                if content?.failed == true {
                    recovery
                }
                if let snapshot = current, let lead = leadBlock {
                    blockCell(lead.kind, snapshot: snapshot, lead: true)
                        .environment(\.nativeOverviewReferenceDate, referenceDate ?? shell.now)
                } else if isLoading {
                    NativeOverviewHeroPlaceholder(
                        month: shell.month(reference: referenceDate), lead: content?.value == nil ? nil : leadBlock)
                }
            }
            .padding(.horizontal, Lumen.pageMargin).padding(.bottom, 8)
            .frame(maxWidth: 1100)
            .frame(maxWidth: .infinity)
        }

        fileprivate var page: some View {
            VStack(alignment: .leading, spacing: 28) {
                calculatedContent
                Button {
                    customize = true
                } label: {
                    Label {
                        Text.shell("Customize Overview")
                    } icon: {
                        Image(systemName: "slider.horizontal.3")
                    }
                }
                .buttonStyle(.actionCapsule).frame(maxWidth: .infinity)
                .accessibilityIdentifier("native.overview.customize.bottom")
            }
            .padding(.horizontal, Lumen.pageMargin).padding(.top, Lumen.cardGap).padding(.bottom, 32)
            .frame(maxWidth: 1100)
            .frame(maxWidth: .infinity)
        }

        fileprivate var compactHistory: Bool {
            guard let current, current.usesDefaultOverview(blocks: content?.value?.blocks) else { return false }
            if current.query.period.start > current.query.today { return false }
            return current.capital.monthChange == nil
                || (current.usesSimpleOverview(blocks: content?.value?.blocks)
                    && (amountsHidden || current.capital.monthChange?.isZero == true))
        }

        fileprivate var visibleBlocks: [DashboardBlock] {
            guard let current, current.usesDefaultOverview(blocks: content?.value?.blocks) else {
                let closed = current.map { $0.query.period.end < $0.query.today } ?? false
                return blocks.filter { !$0.hidden && !(closed && [.week, .topSpending].contains($0.kind)) }
            }
            let simple = current.usesSimpleOverview(blocks: content?.value?.blocks)
            var kinds: [DashboardBlockKind] = [.cashFlow]
            if simple { kinds.append(.accounts) }
            if current.hasWeeklyContext {
                kinds.append(.week)
                if current.week.categories.count > 1 { kinds.append(.topSpending) }
            }
            if !compactHistory { kinds.append(.netWorth) }
            kinds.append(contentsOf: current.capitalBlocks(hidden: amountsHidden))
            kinds.append(.goals)
            if !simple { kinds.append(.accounts) }
            if !current.upcoming.isEmpty { kinds.append(.upcomingPayments) }
            if current.categories.count > 1 { kinds.append(.categories) }
            if !simple || content?.value?.trips.isEmpty == false { kinds.append(.context) }
            if !simple || content?.value?.workInsight != nil { kinds.append(.insights) }
            let offered = Set(NativeOverviewState.defaultBlocks.map(\.kind))
            return kinds.filter(offered.contains).map { DashboardBlock(kind: $0) }
        }

        fileprivate var leadBlock: DashboardBlock? {
            visibleBlocks.first.flatMap { $0.kind.isOverviewTile ? nil : $0 }
        }

        fileprivate var isRegularWidth: Bool { widthClass == .regular }
        fileprivate var isExtraLargeText: Bool { textSize >= .xxLarge }
        fileprivate var minimumTileWidth: CGFloat { isExtraLargeText ? 440 : 180 }
        fileprivate var minimumColumnWidth: CGFloat { isRegularWidth ? (isExtraLargeText ? 456 : 380) : .infinity }

        fileprivate func blockCell(
            _ kind: DashboardBlockKind, snapshot: NativeOverviewSnapshot, lead: Bool
        ) -> some View {
            VStack(alignment: .leading, spacing: 28) {
                blockView(kind, snapshot: snapshot, lead: lead)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(NativeOverviewBlockSurface(kind: kind, lead: lead))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.overview.block.\(String(describing: kind))")
            .layoutValue(key: NativeOverviewBlockSpans.self, value: lead)
        }
    }
    private extension NativeOverviewScreen {
        var recovery: some View {
            VStack(alignment: .leading) {
                Text.shell("Overview changes could not be saved. Your current layout is kept.")
                Button {
                    Task { await content?.load() }
                } label: {
                    Text.shell("Retry")
                }.buttonStyle(.actionCapsule)
            }
        }

        func reload() async {
            failed = false
            guard let input else { snapshot = nil; return }
            let hold = Task {
                do { try await Task.sleep(for: LumenHeroMotion.hold) } catch { return }
                if !Task.isCancelled { outgoing = nil }
            }
            defer { hold.cancel() }
            do {
                let result = try await withTaskCancellationHandler {
                    try await offMainActor {
                        try Task.checkCancellation()
                        return try NativeOverviewProjection.calculate(read: input.read, query: input.query)
                    }
                } onCancel: {
                    hold.cancel()
                }
                try Task.checkCancellation()
                guard self.input == input else { return }
                snapshot = result
                outgoing = nil
            } catch {
                if !Task.isCancelled {
                    failed = true
                    outgoing = nil
                }
            }
        }

        var mood: LumenMood {
            guard let snapshot = current, !snapshot.usesSimpleOverview(blocks: content?.value?.blocks),
                let summary = snapshot.overviewDifferenceSummary(hidden: amountsHidden, locale: locale)
            else { return .neutral }
            return DifferenceCardContent(summary: summary, locale: locale).lumenMood
        }

        @ViewBuilder var monthPicker: some View {
            if let today = NativeFinancialDay.from(referenceDate ?? shell.now),
                let day = NativeFinancialDay.from(shell.month(reference: referenceDate))
            {
                let recorded = ledger?.book?.eventDates
                let earliest = min(
                    recorded?.lowerBound ?? today, ledger?.book?.openings.map(\.date).min() ?? today)
                let latest = max(recorded?.upperBound ?? today, today)
                RootMonthRow(
                    identifier: "native.overview.period", bounds: earliest...latest, today: today,
                    selected: NativeStoryMonth(containing: day), inset: widthClass == .regular ? Lumen.pageMargin : 16
                ) { month in
                    guard let next = month.displayDate(in: .current) else { return }
                    chartMotion.request()
                    monthSteps += 1
                    outgoing = current?.query.period
                    shell.selectMonth(next)
                }
            }
        }
    }
#endif
