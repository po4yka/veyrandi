#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewTripLinkPicker: View {
        private struct Key: Equatable {
            let query: NativeTransactionQuery
            let spaceID: SpaceID
            let generation: Revision
            let locale: Locale
            let hidden: Bool
            let today: FinancialDate
            let lifeTime: NativeLifeTime?
        }

        @Binding var selection: Set<UUID>
        let dates: FinancialDateRange?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Figures private var figures
        @State private var query = NativeTransactionQuery()
        @State private var groups: NativeRecordLinkGroups?
        @State private var searched = ""
        @State private var linkedAtOpening: Set<UUID>

        init(selection: Binding<Set<UUID>>, dates: FinancialDateRange?) {
            _selection = selection
            self.dates = dates
            _linkedAtOpening = State(initialValue: selection.wrappedValue)
        }

        private var today: FinancialDate? { ledger.financialDay(referenceDate ?? shell.now) }

        private var key: Key? {
            guard let book = ledger.book, let today else { return nil }
            return .init(
                query: query, spaceID: book.spaceID, generation: book.generation, locale: locale, hidden: hidden,
                today: today, lifeTime: figures.modelBasis)
        }

        private var unavailable: [UUID] {
            guard searched.isEmpty, let book = ledger.book else { return [] }
            return selection.subtracting(book.events.filter { $0.metadata.state.isActive }.map(\.id.rawValue))
                .sorted { $0.uuidString < $1.uuidString }
        }

        var body: some View {
            List {
                if let groups {
                    let missing = unavailable
                    let hasLinked = !groups.linked.isEmpty || !missing.isEmpty
                    if hasLinked { linkedSection(groups.linked, missing: missing) }
                    daySections(groups.insideDates) {
                        if let dates, dates.start != dates.end { NativeOverviewDateRange(period: dates) }
                    }
                    daySections(groups.others) {
                        if hasLinked || !groups.insideDates.isEmpty { Text.shell("Other records") }
                    }
                    if groups.linked.isEmpty, groups.insideDates.isEmpty, groups.others.isEmpty {
                        noRecords.lumenOpenRows()
                    }
                }
            }
            .accessibilityIdentifier("native.overview.trip.links")
            .lumenPage()
            .searchable(text: $query.text, prompt: Text.shell("Search"))
            .navigationTitle(Text.shell("Link existing records"))
            .task(id: key) { await load() }
        }

        private func load() async {
            guard let key, let book = ledger.book else { groups = nil; return }
            if !key.query.text.isEmpty { try? await Task.sleep(for: .milliseconds(150)) }
            let found = await NativeRecordLinkQuery(query: key.query, linked: linkedAtOpening, dates: dates).search(
                book: book, locale: key.locale, hidden: key.hidden, today: key.today,
                lifeTime: key.lifeTime.map { .init(time: $0, refunds: ledger.lifeTimeRefunds) })
            guard !Task.isCancelled else { return }
            groups = found
            searched = key.query.text
        }

        @ViewBuilder private var noRecords: some View {
            if searched.isEmpty {
                NativeNoRecords(title: "No records yet", symbol: "tray")
            } else {
                NativeNoRecords()
                if hidden {
                    Text.shell("Amounts are hidden. Search does not match amounts.")
                        .font(Font.allo(.footnote)).foregroundStyle(Color.primary)
                }
            }
        }

        private func linkedSection(_ records: [LedgerEvent], missing: [UUID]) -> some View {
            let count = records.count + missing.count
            return Section {
                ForEach(Array(records.enumerated()), id: \.element.id) { index, event in
                    row(event, showsDate: true).lumenListRow(.init(index: index, count: count))
                }
                ForEach(Array(missing.enumerated()), id: \.element) { index, id in
                    Button {
                        selection.remove(id)
                    } label: {
                        Text.shell("Unlink unavailable record")
                    }
                    .buttonStyle(.actionCapsule)
                    .lumenListRow(.init(index: records.count + index, count: count))
                }
            } header: {
                Text.shell("Linked records").foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func daySections(
            _ days: [NativeTransactionDay], @ViewBuilder title: @escaping () -> some View
        ) -> some View {
            ForEach(days) { day in
                Section {
                    ForEach(Array(day.records.enumerated()), id: \.element.id) { index, event in
                        row(event, showsDate: false).lumenListRow(.init(index: index, count: day.records.count))
                    }
                } header: {
                    VStack(alignment: .leading, spacing: 8) {
                        if day.id == days.first?.id { title().foregroundStyle(Lumen.secondaryInk) }
                        NativeTransactionDayHeader(day: day, today: today)
                    }
                    .textCase(nil)
                }
                .modifier(NativeTransactionDayBlock(day: day))
            }
        }

        @ViewBuilder private func row(_ event: LedgerEvent, showsDate: Bool) -> some View {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    NativeTransactionRow(event: event, showsDate: showsDate)
                        .accessibilityHidden(true)
                    linkToggle(event, showsDate: showsDate)
                        .labelsHidden()
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .accessibilityElement(children: .contain)
            } else {
                linkToggle(event, showsDate: showsDate)
            }
        }

        private func linkToggle(_ event: LedgerEvent, showsDate: Bool) -> some View {
            Toggle(
                isOn: Binding(
                    get: { selection.contains(event.id.rawValue) },
                    set: { selected in
                        if selected {
                            selection.insert(event.id.rawValue)
                        } else {
                            selection.remove(event.id.rawValue)
                        }
                    })
            ) {
                NativeTransactionRow(event: event, showsDate: showsDate)
            }
            .accessibilityIdentifier("native.overview.trip.link.\(event.id.rawValue.uuidString)")
        }
    }
#endif
