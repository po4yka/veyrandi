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
                    Section {
                        if hidden {
                            Text(verbatim: OverviewPresentation.period(report.covered, locale: locale))
                                .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                                .listRowSeparator(.hidden)
                        }
                        NativeAnalyticsReportNotice(report: report, showsShares: true)
                        if report.holdsImported { NativeImportedHistoryLine() }
                        NativeCategoriesBreakdown(
                            model: NativeCategoriesModel(
                                report: report, figures: figures, chosenPeriod: session.filter.period))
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
#endif
