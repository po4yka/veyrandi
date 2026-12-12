#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAnalyticsCategoriesPage: View {
        @Bindable var session: NativeAnalyticsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var filtering = false

        var body: some View {
            LumenList {
                if !hidden, !session.filter.isEmpty { filterBar.lumenOpenRows() }
                if let report = session.categoriesReport {
                    let life = figures.basis?.expense(report.life)
                    Section {
                        if hidden || session.filter.period != report.covered {
                            Text(verbatim: OverviewPresentation.period(report.covered, locale: locale))
                                .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                        }
                        NativeAnalyticsReportNotice(report: report, showsShares: true)
                        if report.holdsImported { NativeImportedHistoryLine() }
                        if figures.basis != nil { lifeTotal(life, report: report) }
                        NativeOverviewCategoryBreakdown(
                            categories: report.categories, fullList: true,
                            life: figures.basis == nil ? nil : life?.categories ?? [:], figures: figures
                        ) {
                            .analytics(.categoryRecords(categoryID: $0.categoryID?.rawValue, filtered: true))
                        }
                    }
                    if !hidden, !report.accounts.isEmpty { accounts(report) }
                } else if session.failed {
                    Text.shell("The report could not be calculated. Check its source and period.").lumenOpenRows()
                } else {
                    ProgressView()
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
                        session.filter.account = row.accountID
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
                    session.filter.period = nil
                }
            }
            if let name = accountName {
                chip(name, id: "account") { session.filter.account = nil }
            }
            if let name = categoryName {
                chip(name, id: "category") { session.filter.category = nil }
            }
        }

        private func lifeTotal(_ life: NativeLifeTimeFlow?, report: NativeAnalyticsReport) -> some View {
            let estimated = report.estimate.expense
            let entry = FigureEntry(
                hours: life?.expense, money: report.expense?.value, as: .level, estimated: estimated)
            return LabeledContent {
                if let value = figures.values([entry])?.first {
                    LumenTimeText(value: value, size: .row, estimated: estimated, signed: false)
                } else {
                    LumenMoneyText(money: OverviewPresentation.money(report.expense), size: .row, estimated: estimated)
                }
            } label: {
                Text.shell("Expense")
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.analytics.categories.lifeTotal")
        }

        private var accountName: String? {
            session.filter.account.flatMap { id in ledger.book?.accounts.first { $0.id == id }?.name }
        }

        private var categoryName: String? {
            session.filter.category.flatMap { id in ledger.book?.catalog.categories.first { $0.id == id }?.name }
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
        @Bindable var session: NativeAnalyticsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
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
                    session.filter.period = isCustom ? range : nil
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
                    Picker(selection: $session.filter.account) {
                        Text.shell("All accounts").tag(EntityID<Account>?.none)
                        ForEach(ledger.book?.accounts ?? [], id: \.id) { account in
                            Text(verbatim: account.name).tag(EntityID<Account>?.some(account.id))
                        }
                    } label: {
                        Text.shell("Account")
                    }
                    .accessibilityIdentifier("native.analytics.filter.accountPicker")
                    Picker(selection: $session.filter.category) {
                        Text.shell("All categories").tag(EntityID<VeyrandiCore.Category>?.none)
                        ForEach(ledger.book?.catalog.categories ?? [], id: \.id) { category in
                            Text(verbatim: category.name).tag(EntityID<VeyrandiCore.Category>?.some(category.id))
                        }
                    } label: {
                        Text.shell("Category")
                    }
                    .accessibilityIdentifier("native.analytics.filter.categoryPicker")
                }
            }
            .navigationTitle(Text.shell("Filters")).toolbarTitleDisplayMode(.inline)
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
                if session.filter.period != nil { session.filter.period = range }
            }
            .onChange(of: end) { if session.filter.period != nil { session.filter.period = range } }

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
