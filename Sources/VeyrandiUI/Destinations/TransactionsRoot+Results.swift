#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension TransactionsRoot {
        @ViewBuilder func results(_ book: LedgerBook) -> some View {
            if searchesNoRecord(in: book) {
                veil { if query == NativeTransactionQuery() { draftsBlock } }
                Group { noResults }.lumenOpenRows()
            } else {
                foundResults(book)
            }
        }

        private func searchesNoRecord(in book: LedgerBook) -> Bool {
            isSearchPresented && query.state != .planned && query.state != .draft
                && !book.events.contains { $0.metadata.state.isActive }
        }

        @ViewBuilder private func foundResults(_ book: LedgerBook) -> some View {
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
                    NativeAddRecordButton { shell.presentAdd(on: day, from: "native.transactions.dayAdd") }
                        .accessibilityIdentifier("native.transactions.dayAdd")
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
            } else {
                NativeNoRecords()
            }
        }

        func recordRow(_ event: LedgerEvent, book: LedgerBook, place: LumenRowPlace) -> some View {
            recordRowAction(event, book: book)
                .modifier(NativeSavedRowMark(record: event.id))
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

        @ViewBuilder private func recordRowAction(_ event: LedgerEvent, book: LedgerBook) -> some View {
            let label = HStack {
                if selecting {
                    Image(systemName: selected.contains(event.id) ? "checkmark.circle.fill" : "circle")
                        .accessibilityHidden(true)
                }
                NativeTransactionRow(event: event, showsDate: false)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            if besideRecordPane && !selecting {
                label.accessibilityAddTraits(.isButton)
            } else {
                Button {
                    if selecting {
                        if !shell.transactions.selected.insert(event.id).inserted {
                            shell.transactions.selected.remove(event.id)
                        }
                    } else {
                        shell.openRecord(spaceID: book.spaceID.rawValue, eventID: event.id.rawValue)
                    }
                } label: {
                    label
                }
                .buttonStyle(.plain)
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
