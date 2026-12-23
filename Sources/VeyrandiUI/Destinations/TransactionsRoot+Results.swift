#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension TransactionsRoot {
        @ViewBuilder func results(_ book: LedgerBook) -> some View {
            if let results = shownResults ?? pendingResults {
                let waiting = memo?.key != resultsKey && !refreshing
                switch query.state {
                case .planned:
                    if results.plans.isEmpty {
                        if !waiting { Group { noResults }.lumenOpenRows() }
                    } else {
                        veil { NativeTransactionPlanRows(plans: results.plans).lumenPending(waiting) }
                    }
                case .draft:
                    if drafts?.retained.isEmpty != false {
                        Group { noResults }.lumenOpenRows()
                    } else {
                        veil { draftsBlock }
                    }
                case .recorded, .future, nil:
                    veil { if query == NativeTransactionQuery() { draftsBlock } }
                    if !waiting, results.days.isEmpty { Group { noResults }.lumenOpenRows() }
                    recordedDays(results, book: book, waiting: waiting)
                        .lumenPending(waiting, mask: previousDayQuery == nil)
                }
            } else if let memo, memo.key == resultsKey {
                Text.shell("Choose a valid date range and current-space filters.").lumenOpenRows()
            }
        }

        @ViewBuilder private func recordedDays(_ results: NativeTransactionResults, book: LedgerBook, waiting: Bool)
            -> some View
        {
            let compact = results.hasSingleDayTotal
            let summary = NativeTransactionSummary(
                count: results.count, totals: results.totals, days: results.days, countOnly: compact
            )
            .redacted(reason: waiting ? .placeholder : [])
            let trailing = isSearchPresented && !compact
            if !results.days.isEmpty, !compact, !trailing {
                summary
                    .lumenUnitPhase()
                    .lumenOpenRows()
            }
            ForEach(results.days) { day in
                Section {
                    ForEach(Array(day.records.enumerated()), id: \.element.id) { index, event in
                        recordRow(event, book: book, place: .init(index: index, count: day.records.count))
                            .lumenUnitPhase()
                    }
                } header: {
                    VStack(alignment: .leading, spacing: 4) {
                        if compact { summary }
                        NativeTransactionDayHeader(day: day, today: today)
                    }
                    .textCase(nil)
                    .lumenUnitPhase()
                }
                .modifier(NativeTransactionDayBlock(day: day))
            }
            if !results.days.isEmpty, trailing {
                summary
                    .lumenUnitPhase()
                    .lumenOpenRows()
            }
        }

        func veil(@ViewBuilder _ rows: () -> some View) -> some View {
            Group(content: rows).lumenListRows(separate: besideRecordPane)
        }

        @ViewBuilder fileprivate var draftsBlock: some View {
            if let drafts {
                NativeEntryRetainedDrafts(entry: drafts, hidden: hidden) { draft in
                    rowAdd = .draft(draft.id)
                    rowEditing = true
                }
            }
        }

        var recentSearches: some View {
            NativeTransactionRecentSearches(
                searches: recents,
                run: { search in
                    shell.transactions.query.text = search
                    shell.transactions.rememberSearch(search, space: ledger.spaceID, amountsHidden: hidden)
                },
                remove: { shell.transactions.removeRecentSearch($0, space: ledger.spaceID) },
                clear: { shell.transactions.clearRecentSearches(space: ledger.spaceID) })
        }

        @ViewBuilder fileprivate var noResults: some View {
            if showsEmptyMonth {
                EmptyView()
            } else if let day = query.day, query.appliedFilters(amountsHidden: hidden) == [.day], query.text.isEmpty {
                VStack(spacing: 12) {
                    Text.shell("No records on this day")
                        .font(Font.allo(.body, weight: .medium))
                        .multilineTextAlignment(.center)
                    Button {
                        shell.presentAdd(on: day, from: "native.transactions.dayAdd")
                    } label: {
                        Text.shell("Add a record")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.transactions.dayAdd")
                    .nativeWriteControl()
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
            } else {
                ContentUnavailableView {
                    if verticalSizeClass == .compact && textSize.isAccessibilitySize {
                        Text.shell("No matching records")
                    } else {
                        Label {
                            Text.shell("No matching records")
                        } icon: {
                            Image(systemName: "magnifyingglass")
                        }
                    }
                } actions: {
                    if !query.appliedFilters(amountsHidden: hidden).isEmpty {
                        Button {
                            var cleared = NativeTransactionQuery()
                            if isSearchPresented { cleared.text = query.text }
                            shell.transactions.query = cleared
                        } label: {
                            Text.shell("Clear filters")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.transactions.empty.clear")
                    }
                }
            }
        }

        func recordRow(_ event: LedgerEvent, book: LedgerBook, place: LumenRowPlace) -> some View {
            Button {
                if selecting {
                    if !shell.transactions.selected.insert(event.id).inserted {
                        shell.transactions.selected.remove(event.id)
                    }
                } else {
                    shell.openRecord(spaceID: book.spaceID.rawValue, eventID: event.id.rawValue)
                }
            } label: {
                HStack {
                    if selecting {
                        Image(systemName: selected.contains(event.id) ? "checkmark.circle.fill" : "circle")
                            .accessibilityHidden(true)
                    }
                    NativeTransactionRow(event: event, showsDate: false)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .tag(event.id)
            .modifier(
                NativeTransactionSelectionValue(
                    selecting: selecting, selected: selected.contains(event.id),
                    open: besideRecordPane && shell.shownRecordID == event.id.rawValue)
            )
            .accessibilityIdentifier("native.transaction.\(event.id.rawValue.uuidString)")
            .lumenSwipeRow(
                selecting || !(besideRecordPane && shell.shownRecordID == event.id.rawValue) ? place : nil,
                separate: besideRecordPane
            ) {
                if writable, !selecting {
                    if NativeRecordActions.canEdit(event) { editAction(event) }
                    selectAction(event)
                }
            } trailing: {
                if writable, !selecting { trashAction(event) }
            }
            .contextMenu {
                if writable, !selecting {
                    if NativeRecordActions.canEdit(event) {
                        editAction(event)
                        duplicateAction(event)
                    }
                    selectAction(event)
                    trashAction(event)
                }
            }
        }

        @ViewBuilder var selectionActions: some View {
            Button {
                shell.transactions.selecting.toggle()
                if !selecting { shell.transactions.selected.removeAll() }
            } label: {
                Text.shell(selecting ? "Done" : "Select")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.select")
            if selecting {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        selectionEdit; selectionTrash
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        selectionEdit; selectionTrash
                    }
                }
            }
        }
    }
#endif
