#if DEBUG
    import SwiftUI
    import VeyrandiPresentation

    struct PrototypeTransactionsPage: View {
        @Binding var book: PrototypeBook
        @Binding var selection: Set<PrototypeRecord.ID>
        let search: String
        let hidden: Bool
        let editing: Bool
        let onEdit: () -> Void
        let onTrash: (Set<PrototypeRecord.ID>) -> Void
        @State private var sortOrder = [KeyPathComparator(\PrototypeRecord.day, order: .reverse)]
        @State private var selectedDay: Int?
        @FocusState private var tableFocused: Bool

        private var periodRecords: [PrototypeRecord] { book.records.filter { $0.day >= PrototypePeriod.start } }

        private var records: [PrototypeRecord] {
            let shown =
                selectedDay.map { day in periodRecords.filter { PrototypePeriod.day($0.day) == day } } ?? periodRecords
            let found =
                search.isEmpty
                ? shown
                : shown.filter {
                    $0.payee.localizedCaseInsensitiveContains(search)
                        || $0.category.localizedCaseInsensitiveContains(search)
                }
            return found.sorted(using: sortOrder)
        }

        private var byDay: Bool { sortOrder.first?.keyPath == \PrototypeRecord.day }

        private var days: [(day: Date, records: [PrototypeRecord])] {
            Dictionary(grouping: records, by: \.day)
                .map { (day: $0.key, records: $0.value) }
                .sorted { sortOrder.first?.order == .forward ? $0.day < $1.day : $0.day > $1.day }
        }

        var body: some View {
            GeometryReader { proxy in
                let width = proxy.size.width
                let showsAccount = width >= 620
                let showsDate = !byDay && width >= 500
                VStack(alignment: .leading, spacing: Lumen.cardGap) {
                    PrototypeLead(
                        records: periodRecords, hidden: hidden, stacked: width < 600, selectedDay: $selectedDay
                    )
                    .padding(.horizontal, Lumen.pageMargin)
                    table(showsAccount: showsAccount, showsDate: showsDate)
                        .id("\(showsAccount) \(showsDate)")
                        .task(id: "\(showsAccount) \(showsDate) \(Int(width))") {
                            try? await Task.sleep(for: .milliseconds(60))
                            PrototypeTableFit.apply()
                        }
                        .modifier(commands)
                        .focused($tableFocused)
                        .overlay(alignment: .topLeading) { dayOrder }
                        .scrollContentBackground(.hidden)
                        .alternatingRowBackgrounds(.disabled)
                        .clipShape(.rect(cornerRadius: Lumen.cardRadius - 6, style: .continuous))
                        .macCard(padding: 6)
                        .padding(.horizontal, Lumen.pageMargin)
                        .padding(.bottom, Lumen.pageMargin)
                }
                .padding(.top, 8)
            }
            .onAppear { tableFocused = true }
            .onChange(of: editing) { if !editing { tableFocused = true } }
            .onChange(of: sortOrder) { old, new in
                let day = \PrototypeRecord.day
                if new.first?.keyPath == day, old.first?.keyPath != day, new.first?.order == .forward {
                    sortOrder = [KeyPathComparator(day, order: .reverse)]
                }
            }
        }

        private var commands: PrototypeTableCommands {
            PrototypeTableCommands(selection: $selection, onEdit: onEdit, onTrash: onTrash) { selectedDay = nil }
        }

        @ViewBuilder private var dayOrder: some View {
            if byDay, let order = sortOrder.first?.order {
                PrototypeDayOrderButton(order: order) {
                    sortOrder = [
                        KeyPathComparator(\PrototypeRecord.day, order: order == .forward ? .reverse : .forward)
                    ]
                }
                .frame(height: 28)
                .padding(.leading, PrototypeDayOrderButton.leading)
            }
        }

        private func table(showsAccount: Bool, showsDate: Bool) -> some View {
            Table(of: PrototypeRecord.self, selection: $selection, sortOrder: $sortOrder) {
                TableColumn(PrototypeWords.record, value: \.payee) { record in
                    PrototypeRecordCell(record: record, showsAccount: !showsAccount)
                }
                .width(min: 180, ideal: 320)
                if showsAccount {
                    TableColumn(PrototypeWords.account, value: \.account) { record in
                        Text(record.account).font(Font.allo(.subheadline)).modifier(PrototypeSecondaryInk()).lineLimit(
                            1)
                    }
                    .width(min: 90, ideal: 150, max: 220)
                }
                if showsDate {
                    TableColumn(PrototypeWords.date, value: \.day) { record in
                        Text(record.day.formatted(.dateTime.month(.abbreviated).day()))
                            .font(Font.allo(.subheadline)).modifier(PrototypeSecondaryInk())
                    }
                    .width(70)
                }
                TableColumn(PrototypeWords.amount, value: \.amountOrder) { record in
                    PrototypeAmountText(record: record, hidden: hidden).frame(maxWidth: .infinity, alignment: .trailing)
                }
                .width(min: 110, ideal: 130, max: 170)
                .alignment(.trailing)
            } rows: {
                if byDay {
                    ForEach(days, id: \.day) { day in
                        Section {
                            ForEach(day.records) { TableRow($0) }
                        } header: {
                            PrototypeDayHeader(day: day.day, records: day.records, hidden: hidden)
                        }
                    }
                } else {
                    ForEach(records) { TableRow($0) }
                }
            }
        }
    }

    struct PrototypeTableCommands: ViewModifier {
        @Binding var selection: Set<PrototypeRecord.ID>
        let onEdit: () -> Void
        let onTrash: (Set<PrototypeRecord.ID>) -> Void
        let onExit: () -> Void

        func body(content: Content) -> some View {
            content
                .contextMenu(forSelectionType: PrototypeRecord.ID.self) { ids in
                    if ids.count == 1 {
                        Button(PrototypeWords.edit) {
                            selection = ids
                            onEdit()
                        }
                    }
                    if !ids.isEmpty { Button(PrototypeWords.moveToTrash, role: .destructive) { onTrash(ids) } }
                } primaryAction: { ids in
                    selection = ids
                    onEdit()
                }
                .onDeleteCommand { onTrash(selection) }
                .onExitCommand(perform: onExit)
        }
    }
#endif
