#if os(iOS)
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
        @Environment(\.nativeRootHeader) private var rootHeader
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.horizontalSizeClass) private var widthClass
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeOverviewValuationInstant) private var valuationInstant
        @State private var month = Date()
        @State private var now = Date()
        @State private var snapshot: NativeOverviewSnapshot?
        @State private var failed = false
        @State private var customize = false
        @State private var reviewRates = false
        @State private var addingAccount = false
        @State private var chartMotion = NativeOverviewChartMotion()

        private var minimumTileWidth: CGFloat { widthClass == .regular ? 220 : 160 }

        private var input: NativeOverviewInput? {
            guard let read = ledger.financialRead, let currency = currency?.value?.reportingCurrency,
                let period = OverviewPresentation.month(containing: month),
                let today = NativeFinancialDay.from(referenceDate ?? now),
                let query = try? NativeOverviewQuery(
                    period: period, today: today,
                    firstWeekday: referenceDate == nil ? (Calendar.current.firstWeekday + 5) % 7 + 1 : 1,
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
                VStack(alignment: .leading, spacing: 28) {
                    if let rootHeader { rootHeader }
                    monthPicker
                    if content?.failed == true {
                        recovery
                    }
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
                .padding(.horizontal, 20).padding(.bottom, 32)
                .frame(maxWidth: 1100)
                .frame(maxWidth: .infinity)
            }
            .accessibilityIdentifier("native.accounts")
            .rootChrome(for: .overview)
            .environment(\.overviewCustomizePresentation, $customize)
            .sheet(isPresented: $customize) { NativeOverviewCustomization() }
            .sheet(isPresented: $reviewRates) { NativeOverviewCurrencySheet(addRate: false) }
            .sheet(isPresented: $addingAccount) {
                NativeSetupView(purpose: .additionalAccount, onAccepted: { addingAccount = false })
            }
            .task(id: input) { await reload() }
            .task {
                if let referenceDate {
                    month = referenceDate; now = referenceDate
                }
                await content?.load()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    now = Date()
                }
            }
        }

        @ViewBuilder private var calculatedContent: some View {
            if let snapshot = current {
                dashboard(snapshot)
                    .environment(\.nativeOverviewReferenceDate, referenceDate ?? now)
                if !snapshot.gaps.isEmpty {
                    NavigationLink {
                        unavailableSources(snapshot)
                    } label: {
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
                    shell.present(.settings)
                } label: {
                    Text.shell("Currency and rates")
                }
                .buttonStyle(.actionCapsule)
            } else {
                ProgressView().frame(maxWidth: .infinity)
            }
        }

        @ViewBuilder private func dashboard(_ snapshot: NativeOverviewSnapshot) -> some View {
            let visible = blocks.filter { !$0.hidden }
            let sectionStarts = Array(
                visible.enumerated().filter { index, block in
                    !block.kind.isOverviewTile || index == 0 || !visible[index - 1].kind.isOverviewTile
                })
            if visible.isEmpty {
                Text.shell("All blocks are hidden. Add a block in Customize Overview.")
            }
            ForEach(sectionStarts, id: \.element.kind) { index, block in
                if block.kind.isOverviewTile {
                    let run = Array(visible.dropFirst(index).prefix(while: { $0.kind.isOverviewTile }))
                    NativeOverviewTileLayout(
                        minimumWidth: minimumTileWidth, singleColumn: textSize.isAccessibilitySize
                    ) {
                        ForEach(run, id: \.kind) { tile in NativeOverviewTile(kind: tile.kind, snapshot: snapshot) }
                    }
                } else {
                    blockView(block.kind, snapshot: snapshot, lead: index == 0)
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

    private struct NativeOverviewTileLayout: Layout {
        let minimumWidth: CGFloat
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
            let fitting = min(CGFloat(subviews.count), ((width + spacing) / (minimumWidth + spacing)).rounded(.down))
            let columns = singleColumn ? 1 : max(1, Int(fitting))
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
                            width: cellWidth, height: sizes[index].height))
                }
                rowY += height + spacing
            }
            return (CGSize(width: width, height: max(0, rowY - spacing)), frames)
        }
    }

    private extension NativeOverviewScreen {
        func unavailableSources(_ snapshot: NativeOverviewSnapshot) -> some View {
            List {
                if !snapshot.report.gaps.isEmpty {
                    Section {
                        Text.shell("Review recorded income and expenses, currency rates, and opening balances.")
                        NavigationLink {
                            NativeOverviewCashFlowDetail(snapshot: snapshot)
                        } label: {
                            Text.shell("Cash flow")
                        }
                    }
                }
                unavailableCapital(snapshot)
                if let goal = snapshot.firstGoal, !goal.progress.gaps.isEmpty {
                    Section {
                        Text.shell("Review the goal’s funding and currency rates.")
                        NavigationLink {
                            NativeGoalDetail(goalID: goal.goalID)
                        } label: {
                            Text.shell("Savings goals")
                        }
                    }
                }
                Button {
                    reviewRates = true
                } label: {
                    Text.shell("Currency and rates")
                }
            }
            .navigationTitle(Text.shell("Unavailable values")).toolbarTitleDisplayMode(.inline)
        }

        @ViewBuilder func unavailableCapital(_ snapshot: NativeOverviewSnapshot) -> some View {
            if !snapshot.capital.gaps.isEmpty {
                Section {
                    Text.shell("Review capital sources and dated values.")
                    NavigationLink {
                        NativeOverviewCapitalHistory(snapshot: snapshot)
                    } label: {
                        Text.shell("Net worth")
                    }
                    NavigationLink {
                        NativeOverviewPositions(snapshot: snapshot, liabilities: false)
                    } label: {
                        Text.shell("Assets")
                    }
                    NavigationLink {
                        NativeOverviewPositions(snapshot: snapshot, liabilities: true)
                    } label: {
                        Text.shell("Liabilities")
                    }
                }
            }
        }

        var monthPicker: some View {
            HStack {
                Spacer()
                Button {
                    moveMonth(-1)
                } label: {
                    Image(systemName: "chevron.left").frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text.shell("Previous month"))
                .accessibilityIdentifier("native.overview.previous")
                .disabled(!canMove(-1))
                Text(month, format: .dateTime.year().month(.wide)).font(.headline)
                    .accessibilityIdentifier("native.overview.period")
                Button {
                    moveMonth(1)
                } label: {
                    Image(systemName: "chevron.right").frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text.shell("Next month"))
                .accessibilityIdentifier("native.overview.next")
                .disabled(!canMove(1))
            }
        }

        func moveMonth(_ delta: Int) {
            guard canMove(delta), let next = Calendar.current.date(byAdding: .month, value: delta, to: month) else {
                return
            }
            chartMotion.request()
            month = next
        }

        func canMove(_ delta: Int) -> Bool {
            guard let next = Calendar.current.date(byAdding: .month, value: delta, to: month),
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
        @Entry var nativeOverviewReferenceDate: Date?
        @Entry var nativeOverviewValuationInstant: Date?
    }
#endif
