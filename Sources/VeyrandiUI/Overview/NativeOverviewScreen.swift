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
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeOverviewValuationInstant) private var valuationInstant
        @State private var now = Date()
        @State private var appliedReference: Date?
        @State private var snapshot: NativeOverviewSnapshot?
        @State private var failed = false
        @State private var customize = false
        @State private var addingAccount = false
        @State private var chartMotion = NativeOverviewChartMotion()
        @State private var tilt = LumenTilt()
        @State private var heroVisible = true
        @State private var lightActive = false
        @State private var monthSteps = 0
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private var input: NativeOverviewInput? {
            guard let read = ledger.financialRead, let currency = currency?.value?.reportingCurrency,
                let period = OverviewPresentation.month(containing: shell.overviewMonth),
                let today = NativeFinancialDay.from(referenceDate ?? now),
                let query = try? NativeOverviewQuery(
                    period: period, today: today,
                    firstWeekday: referenceDate == nil ? (locale.calendar.firstWeekday + 5) % 7 + 1 : 1,
                    reportingCurrency: currency, rates: self.currency?.value?.activeRates ?? [],
                    valuationInstant: valuationInstant ?? now, timeZone: .current
                )
            else { return nil }
            return .init(read: read, query: query)
        }

        /// A source edit or foreground return keeps the same month on screen while it recalculates, so pushed
        /// details and selections stay. A month or currency change clears old figures at once.
        private var current: NativeOverviewSnapshot? {
            guard let snapshot, !failed, let query = input?.query, snapshot.query.period == query.period,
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
            .background { Lumen.page.ignoresSafeArea() }
            .environment(tilt)
            .accessibilityIdentifier("native.accounts")
            .rootChrome(for: .overview)
            .environment(\.overviewCustomizePresentation, $customize)
            .sheet(isPresented: $customize) { NativeOverviewCustomization() }
            .sheet(isPresented: $addingAccount) {
                NativeSetupView(purpose: .additionalAccount, onAccepted: { addingAccount = false })
            }
            .task(id: input) { await reload() }
            .onChange(of: current, initial: true) { _, value in snapshots?.publish(value) }
            .task {
                // The example month opens once per reference; a later appearance keeps the chosen month.
                if let referenceDate, appliedReference != referenceDate {
                    appliedReference = referenceDate
                    shell.overviewMonth = referenceDate; now = referenceDate
                }
                await content?.load()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    now = Date()
                }
                updateTilt()
            }
            .onChange(of: [heroVisible, reduceMotion], initial: true) { _, _ in updateTilt() }
            .onAppear { updateTilt() }
            .onDisappear(perform: stopLight)
            .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                Task { @MainActor in updateTilt() }
            }
            .nativeScrubHaptic(monthSteps == 0 ? nil : monthSteps)
        }

        @ViewBuilder private var calculatedContent: some View {
            if let snapshot = current {
                dashboard(snapshot)
                    .environment(\.nativeOverviewReferenceDate, referenceDate ?? now)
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
            // The lead alone leaves no block for the page, so it adds no empty row.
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
            case .cashFlow: NativeOverviewCashFlow(snapshot: snapshot, lead: lead, motion: chartMotion)
            case .accounts: NativeOverviewAccounts(snapshot: snapshot, onAddAccount: { addingAccount = true })
            case .upcomingPayments: NativeOverviewUpcomingSection(snapshot: snapshot)
            case .categories: NativeOverviewCategories(snapshot: snapshot, weekly: false)
            case .context: NativeOverviewTripsSection()
            case .insights: NativeOverviewInsightSection()
            default: NativeOverviewOptionalSection(kind: kind, snapshot: snapshot)
            }
        }

        private var recovery: some View {
            VStack(alignment: .leading) {
                Text.shell("Overview changes could not be saved. Your current layout is kept.")
                Button {
                    Task { await content?.load() }
                } label: {
                    Text.shell("Retry")
                }.buttonStyle(.actionCapsule)
            }
        }

        private func reload() async {
            failed = false
            guard let input else { snapshot = nil; return }
            do {
                let calculation = Task.detached(priority: .userInitiated) {
                    try Task.checkCancellation()
                    return try NativeOverviewProjection.calculate(read: input.read, query: input.query)
                }
                let result = try await withTaskCancellationHandler {
                    try await calculation.value
                } onCancel: {
                    calculation.cancel()
                }
                try Task.checkCancellation()
                guard self.input == input else { return }
                snapshot = result
            } catch {
                if !Task.isCancelled {
                    failed = true
                }
            }
        }
    }

    extension NativeOverviewScreen {
        /// The lead sheet (DESIGN.md section 9, Paper): the space row with the month, and the first block.
        fileprivate var leadSheet: some View {
            VStack(alignment: .leading, spacing: 28) {
                NativeRootHeader(placement: .scroll, trailing: AnyView(monthPicker))
                if content?.failed == true {
                    recovery
                }
                if let snapshot = current, let lead = leadBlock {
                    blockCell(lead.kind, snapshot: snapshot, lead: true)
                        .environment(\.nativeOverviewReferenceDate, referenceDate ?? now)
                }
            }
            .padding(.horizontal, Lumen.pageMargin).padding(.bottom, 8)
            .frame(maxWidth: 1100)
            .frame(maxWidth: .infinity)
            .background(alignment: .top) {
                // The aurora runs up behind the large title and the top overscroll, and fades to the page
                // before the first card.
                NativeOverviewLumen(mood: mood, animated: lightActive)
                    .frame(height: 1000 + 620).padding(.top, -1000)
                    // The lower part of the field is clear, so the aurora counts as off screen before its frame is.
                    .onScrollVisibilityChange(threshold: 0.15) { heroVisible = $0 }
            }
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

        /// The first visible block leads in the sheet unless it is a tile.
        fileprivate var leadBlock: DashboardBlock? {
            visibleBlocks.first.flatMap { $0.kind.isOverviewTile ? nil : $0 }
        }

        fileprivate var isRegularWidth: Bool { widthClass == .regular }
        fileprivate var isExtraLargeText: Bool { textSize >= .xxLarge }
        /// A phone keeps its tiles as they fit. A regular width shows one strip of three by two, or wider tiles at xxL.
        fileprivate var minimumTileWidth: CGFloat { isRegularWidth ? (isExtraLargeText ? 440 : 180) : 160 }
        fileprivate var minimumColumnWidth: CGFloat { isRegularWidth ? (isExtraLargeText ? 456 : 380) : .infinity }

        /// One stack per block, so that a block with several parts keeps one cell. The lead spans the row.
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

    /// The dashboard blocks. They flow row by row in the Customize order, and the lead and a tile strip span the row.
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

    private struct NativeOverviewTileLayout: Layout {
        let minimumWidth: CGFloat
        var maximumColumns = Int.max
        let singleColumn: Bool
        private let spacing: CGFloat = 12

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            arrangement(width: proposal.width, subviews: subviews).size
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            let frames = arrangement(width: bounds.width, subviews: subviews).frames
            for (subview, frame) in zip(subviews, frames) {
                subview.place(
                    at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                    anchor: .topLeading, proposal: ProposedViewSize(frame.size))
            }
        }

        private func arrangement(width proposed: CGFloat?, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
            guard !subviews.isEmpty else { return (.zero, []) }
            let width = proposed.flatMap { $0.isFinite ? max(0, $0) : nil } ?? minimumWidth
            let fitting = NativeBlockFlow.columns(
                width: width, minimum: minimumWidth, spacing: spacing, limit: min(subviews.count, maximumColumns))
            let columns = singleColumn ? 1 : fitting
            let cellWidth = max(0, (width - CGFloat(columns - 1) * spacing) / CGFloat(columns))
            let sizes = subviews.map { $0.sizeThatFits(ProposedViewSize(width: cellWidth, height: nil)) }
            var frames: [CGRect] = []
            var rowY: CGFloat = 0
            for start in stride(from: 0, to: subviews.count, by: columns) {
                let end = min(start + columns, subviews.count)
                let height = sizes[start..<end].map(\.height).max() ?? 0
                for index in start..<end {
                    frames.append(
                        CGRect(
                            x: CGFloat(index - start) * (cellWidth + spacing), y: rowY,
                            width: cellWidth, height: height))
                }
                rowY += height + spacing
            }
            return (CGSize(width: width, height: max(0, rowY - spacing)), frames)
        }
    }

    private extension NativeOverviewScreen {
        /// The aurora drifts and the tilt runs only while the hero is on screen in an active scene, without Reduce
        /// Motion and without Low Power Mode. Off screen, the GPU draws no new frame of the field.
        func updateTilt() {
            let lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
            lightActive = heroVisible && scenePhase == .active && !reduceMotion && !lowPower
            if lightActive { tilt.start() } else { tilt.stop() }
        }

        func stopLight() {
            lightActive = false
            tilt.stop()
        }

        /// The state of the month for the aurora.
        var mood: LumenMood {
            guard let snapshot = current,
                let summary = try? snapshot.differenceSummary(hidden: amountsHidden, locale: locale)
            else { return .neutral }
            return DifferenceCardContent(summary: summary, locale: locale).lumenMood
        }

        var monthPicker: some View {
            NativeRootPeriodStepper(
                identifier: "native.overview", canStepBack: canMove(-1), canStepForward: canMove(1), step: moveMonth
            ) {
                Text(shell.overviewMonth, format: .dateTime.year().month(.abbreviated))
                    .accessibilityIdentifier("native.overview.period")
            }
        }

        func moveMonth(_ delta: Int) {
            guard canMove(delta),
                let next = Calendar.current.date(byAdding: .month, value: delta, to: shell.overviewMonth)
            else {
                return
            }
            chartMotion.request()
            monthSteps += 1
            shell.overviewMonth = next
        }

        func canMove(_ delta: Int) -> Bool {
            guard let next = Calendar.current.date(byAdding: .month, value: delta, to: shell.overviewMonth),
                let period = OverviewPresentation.month(containing: next),
                let today = NativeFinancialDay.from(referenceDate ?? now)
            else { return false }
            let earliest = min(
                ledger.book?.events.map(\.dates.financialDate).min() ?? today,
                ledger.book?.openings.map(\.date).min() ?? today
            )
            let latest = max(ledger.book?.events.map(\.dates.financialDate).max() ?? today, today)
            return period.end >= earliest && period.start <= latest
        }
    }

    public extension EnvironmentValues {
        @Entry internal var overviewCustomizePresentation: Binding<Bool>?
        /// The day that example mode treats as today on every screen; nil uses the real clock.
        @Entry var nativeOverviewReferenceDate: Date?
        @Entry var nativeOverviewValuationInstant: Date?
    }
#endif
