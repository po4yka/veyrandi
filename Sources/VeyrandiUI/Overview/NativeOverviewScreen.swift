#if os(iOS)
    import Combine
    public import Foundation
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeCurrencySession) private var currency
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
        @State private var chartMotion = NativeOverviewChartMotion()
        @State private var monthSteps = 0
        @State private var outgoing: FinancialDateRange?
        @Environment(\.amountsHidden) private var amountsHidden

        private var input: NativeOverviewInput? {
            guard let read = ledger.financialRead, let currency = currency?.value?.reportingCurrency,
                let period = OverviewPresentation.month(containing: shell.overviewMonth),
                let today = NativeFinancialDay.from(referenceDate ?? shell.now),
                let query = overviewQuery(period: period, today: today, currency: currency)
            else { return nil }
            return .init(read: read, query: query)
        }

        private func overviewQuery(
            period: FinancialDateRange, today: FinancialDate, currency: Currency
        ) -> NativeOverviewQuery? {
            do {
                return try NativeOverviewQuery(
                    period: period, today: today,
                    firstWeekday: referenceDate == nil ? (locale.calendar.firstWeekday + 5) % 7 + 1 : 1,
                    reportingCurrency: currency, rates: self.currency?.value?.activeRates ?? [],
                    valuationInstant: valuationInstant ?? shell.now, timeZone: .current
                )
            } catch {
                NativeFailureLog.record("overview query", error)
                return nil
            }
        }

        private var current: NativeOverviewSnapshot? {
            guard let snapshot, !failed, let query = input?.query,
                snapshot.query.period == query.period || snapshot.query.period == outgoing,
                snapshot.query.reportingCurrency == query.reportingCurrency
            else { return nil }
            return snapshot
        }

        private var blocks: [DashboardBlock] {
            content?.value?.blocks ?? NativeOverviewState.defaultBlocks
        }

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    leadSheet
                    page
                }
            }
            .accessibilityIdentifier("native.accounts")
            .rootChrome(for: .overview, mood: mood)
            .environment(\.overviewCustomizePresentation, $customize)
            .sheet(isPresented: $customize) { NativeOverviewCustomization() }
            .sheet(isPresented: $addingAccount) {
                NativeSetupView(purpose: .additionalAccount, onAccepted: { addingAccount = false })
            }
            .task(id: input) { await reload() }
            .onChange(of: current, initial: true) { _, value in snapshots?.publish(value) }
            .task {
                if let referenceDate, appliedReference != referenceDate {
                    appliedReference = referenceDate
                    shell.overviewMonth = referenceDate
                }
                await content?.load()
            }
            .onDisappear { outgoing = nil }
            .nativeScrubHaptic(monthSteps == 0 ? nil : monthSteps)
        }

        @ViewBuilder private var calculatedContent: some View {
            if let snapshot = current {
                dashboard(snapshot)
                    .environment(\.nativeOverviewReferenceDate, referenceDate ?? shell.now)
                if !snapshot.gaps.isEmpty {
                    NavigationLink(value: ledger.spaceID.overviewRoute(.unavailableValues)) {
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
            } else if input == nil {
                Text.shell("Choose a reporting currency to see Overview.")
                Button {
                    shell.present(.settings, from: "native.overview.currencySettings")
                } label: {
                    Text.shell("Currency and rates")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.overview.currencySettings")
                .returnSheetFocus(destination: .overview, origin: "native.overview.currencySettings")
            } else {
                ProgressView().frame(maxWidth: .infinity)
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
                            NativeOverviewTileLayout(
                                minimumWidth: minimumTileWidth, maximumColumns: isRegularWidth ? 3 : .max,
                                singleColumn: textSize.isAccessibilitySize
                            ) {
                                ForEach(run, id: \.kind) { tile in
                                    NativeOverviewTile(kind: tile.kind, snapshot: snapshot).lumenEntrance()
                                }
                            }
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
            case .accounts: NativeOverviewAccounts(snapshot: snapshot, onAddAccount: { addingAccount = true })
            case .upcomingPayments: NativeOverviewUpcomingSection(snapshot: snapshot)
            case .categories: NativeOverviewCategories(snapshot: snapshot, weekly: false)
            case .context: NativeOverviewTripsSection()
            case .insights: NativeOverviewInsightSection()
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

        fileprivate var visibleBlocks: [DashboardBlock] { blocks.filter { !$0.hidden } }

        fileprivate var leadBlock: DashboardBlock? {
            visibleBlocks.first.flatMap { $0.kind.isOverviewTile ? nil : $0 }
        }

        fileprivate var isRegularWidth: Bool { widthClass == .regular }
        fileprivate var isExtraLargeText: Bool { textSize >= .xxLarge }
        fileprivate var minimumTileWidth: CGFloat { isRegularWidth ? (isExtraLargeText ? 440 : 180) : 160 }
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

    nonisolated private struct NativeOverviewBlockSpans: LayoutValueKey {
        static let defaultValue = false
    }

    private struct NativeOverviewBlockLayout: Layout {
        let minimumColumn: CGFloat
        let spacing: CGFloat

        private func flow(width: CGFloat, subviews: Subviews) -> (frames: [CGRect?], height: CGFloat) {
            NativeBlockFlow.frames(
                width: width, minimumColumn: minimumColumn, spacing: spacing,
                blocks: subviews.map { subview in
                    .init(spans: subview[NativeOverviewBlockSpans.self]) { width in
                        subview.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
                    }
                })
        }

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let width = proposal.replacingUnspecifiedDimensions().width
            return CGSize(width: width, height: flow(width: width, subviews: subviews).height)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            for (subview, frame) in zip(subviews, flow(width: bounds.width, subviews: subviews).frames) {
                guard let frame else { continue }
                subview.place(
                    at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                    anchor: .topLeading, proposal: ProposedViewSize(frame.size))
            }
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
                try? await Task.sleep(for: LumenHeroMotion.hold)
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
            guard let snapshot = current,
                let summary = snapshot.overviewDifferenceSummary(hidden: amountsHidden, locale: locale)
            else { return .neutral }
            return DifferenceCardContent(summary: summary, locale: locale).lumenMood
        }

        @ViewBuilder var monthPicker: some View {
            if let today = NativeFinancialDay.from(referenceDate ?? shell.now),
                let day = NativeFinancialDay.from(shell.overviewMonth)
            {
                let earliest = min(
                    ledger.book?.events.map(\.dates.financialDate).min() ?? today,
                    ledger.book?.openings.map(\.date).min() ?? today)
                let latest = max(ledger.book?.events.map(\.dates.financialDate).max() ?? today, today)
                RootMonthRow(
                    identifier: "native.overview.period", bounds: earliest...latest, today: today,
                    selected: NativeStoryMonth(containing: day), inset: widthClass == .regular ? Lumen.pageMargin : 16
                ) { month in
                    guard let next = month.displayDate(in: .current) else { return }
                    chartMotion.request()
                    monthSteps += 1
                    outgoing = current?.query.period
                    shell.overviewMonth = next
                }
            }
        }
    }

    public extension EnvironmentValues {
        @Entry internal var overviewCustomizePresentation: Binding<Bool>?
        @Entry var nativeOverviewReferenceDate: Date?
        @Entry var nativeOverviewValuationInstant: Date?
    }
#endif
