#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAnalyticsCategoriesPage: View {
        let session: NativeAnalyticsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var filtering = false

        var body: some View {
            LumenList {
                if !hidden, !session.filter.isEmpty { filterBar.lumenOpenRows() }
                if let report = session.categoriesReport {
                    let life = figures.measure { $0.expense(report.life) }
                    let total = totalTime(life, report: report)
                    Section {
                        if hidden || session.filter.period != report.covered {
                            Text(verbatim: OverviewPresentation.period(report.covered, locale: locale))
                                .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                        }
                        NativeAnalyticsReportNotice(report: report, showsShares: true)
                        if report.holdsImported { NativeImportedHistoryLine() }
                        if figures.showsTime { lifeTotal(total, report: report) }
                        NativeOverviewCategoryBreakdown(
                            categories: report.categories, fullList: true,
                            life: total == nil ? nil : life?.categories ?? [:], figures: figures
                        ) {
                            .analytics(.categoryRecords(categoryID: $0.categoryID?.rawValue, filtered: true))
                        }
                    }
                    if !hidden, !report.accounts.isEmpty { accounts(report) }
                } else if session.failed {
                    Text.shell("The report could not be calculated. Check its source and period.").lumenOpenRows()
                } else {
                    LumenWaitRows()
                }
            }
            .accessibilityIdentifier("native.analytics.categories")
            .navigationTitle(Text.shell("Categories")).toolbarTitleDisplayMode(.inline)
            .toolbar {
                if !hidden {
                    ToolbarItem(placement: .topBarTrailing) { filterButton }
                }
            }
            .sheet(isPresented: $filtering) { NativeAnalyticsFilterSheet(session: session, now: ledger.now()) }
        }

        private func accounts(_ report: NativeAnalyticsReport) -> some View {
            Section {
                ForEach(report.accounts, id: \.accountID) { row in
                    Button {
                        session.select(account: row.accountID)
                    } label: {
                        LabeledContent {
                            OverviewAmount(
                                money: OverviewPresentation.money(row.expense),
                                estimated: row.isEstimated,
                                time: figures.spending(row.life, money: row.expense, estimated: row.isEstimated))
                        } label: {
                            Text(verbatim: row.name)
                        }
                    }
                    .accessibilityIdentifier(
                        "native.analytics.account.\(row.accountID.rawValue.uuidString)")
                }
            } header: {
                Text.shell("By account").foregroundStyle(Lumen.secondaryInk)
            }
        }

        private var filterButton: some View {
            Button {
                filtering = true
            } label: {
                Label {
                    if session.filter.isEmpty {
                        Text.shell("Filters")
                    } else {
                        Text.shell("Filters: \(session.filter.count)")
                    }
                } icon: {
                    Image(systemName: "line.3.horizontal.decrease")
                }
            }
            .accessibilityIdentifier("native.analytics.filters")
        }

        private var filterBar: some View {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { chips }.fixedSize(horizontal: true, vertical: false)
                VStack(alignment: .leading, spacing: 8) { chips }
            }
        }

        @ViewBuilder private var chips: some View {
            if let period = session.filter.period {
                chip(OverviewPresentation.period(period, locale: locale), id: "period") {
                    session.select(period: nil)
                }
            }
            if let name = session.selectedAccountName(in: ledger.book) {
                chip(NativeNameMask.name(name, hidden: hidden), id: "account") { session.select(account: nil) }
            }
            if let name = session.selectedCategoryName(in: ledger.book) {
                chip(NativeNameMask.name(name, hidden: hidden), id: "category") { session.select(category: nil) }
            }
        }

        private func totalTime(
            _ life: NativeLifeTimeFlow?, report: NativeAnalyticsReport
        ) -> (shown: String, spoken: String)? {
            guard let life, figures.breakdown(report.categories, life: life.categories) != nil else { return nil }
            return figures.text(
                FigureEntry(
                    hours: life.expense, money: report.expense?.value, as: .level,
                    estimated: report.estimate.expense))
        }

        private func lifeTotal(_ time: (shown: String, spoken: String)?, report: NativeAnalyticsReport) -> some View {
            LabeledContent {
                LumenMoneyText(
                    money: OverviewPresentation.money(report.expense), size: .row, estimated: report.estimate.expense,
                    time: time)
            } label: {
                Text.shell("Spent")
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.analytics.categories.lifeTotal")
        }

        private func chip(_ name: String, id: String, remove: @escaping () -> Void) -> some View {
            Button(action: remove) {
                HStack(spacing: 4) {
                    Text(verbatim: name)
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                }
            }
            .buttonStyle(.actionCapsule)
            .accessibilityLabel(Text.shell("Remove \(name)"))
            .accessibilityIdentifier("native.analytics.filter.\(id)")
        }
    }

    struct NativeAnalyticsFilterSheet: View {
        let session: NativeAnalyticsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @State private var start: Date
        @State private var end: Date

        init(session: NativeAnalyticsSession, now: Date) {
            self.session = session
            _start = State(initialValue: now)
            _end = State(initialValue: now)
        }

        private var custom: Binding<Bool> {
            Binding(
                get: { session.filter.period != nil },
                set: { isCustom in
                    session.select(period: isCustom ? range : nil)
                })
        }

        private var range: FinancialDateRange? {
            guard let first = NativeFinancialDay.from(start), let last = NativeFinancialDay.from(end) else {
                return nil
            }
            return FinancialDateRange.ifValid(start: first, end: last)
        }

        var body: some View {
            NavigationStack {
                stackContent
            }
        }

        @ViewBuilder private var stackContent: some View {
            LumenForm {
                Section {
                    Toggle(isOn: custom) { Text.shell("Custom range") }
                        .accessibilityIdentifier("native.analytics.filter.custom")
                    if session.filter.period != nil {
                        DatePicker(selection: $start, displayedComponents: .date) { Text.shell("Start date") }
                        DatePicker(selection: $end, in: start..., displayedComponents: .date) {
                            Text.shell("End date")
                        }
                    }
                }
                Section {
                    LumenPicker(selection: session.accountSelection) {
                        Text.shell("All accounts").tag(EntityID<Account>?.none)
                        ForEach(ledger.book?.accounts ?? [], id: \.id) { account in
                            Text(verbatim: NativeNameMask.name(account.name, hidden: hidden)).tag(
                                EntityID<Account>?.some(account.id))
                        }
                    } label: {
                        Text.shell("Account")
                    }
                    .accessibilityIdentifier("native.analytics.filter.accountPicker")
                    LumenPicker(selection: session.categorySelection) {
                        Text.shell("All categories").tag(EntityID<VeyrandiCore.Category>?.none)
                        ForEach(ledger.book?.catalog.categories ?? [], id: \.id) { category in
                            Text(verbatim: NativeNameMask.name(category.name, hidden: hidden)).tag(
                                EntityID<VeyrandiCore.Category>?.some(category.id))
                        }
                    } label: {
                        Text.shell("Category")
                    }
                    .accessibilityIdentifier("native.analytics.filter.categoryPicker")
                }
            }
            .lumenSheetTitle("Filters")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }
                }
            }
            .onAppear(perform: adoptDates)
            .onChange(of: start) {
                if end < start { end = start }
                if session.filter.period != nil { session.select(period: range) }
            }
            .onChange(of: end) { if session.filter.period != nil { session.select(period: range) } }

        }

        private func adoptDates() {
            let now = ledger.instant(referenceDate)
            if let period = session.filter.period ?? session.report?.covered,
                let first = NativeFinancialDay.display(period.start), let last = NativeFinancialDay.display(period.end)
            {
                start = first; end = last
            } else {
                start = now; end = now
            }
        }
    }
#endif
